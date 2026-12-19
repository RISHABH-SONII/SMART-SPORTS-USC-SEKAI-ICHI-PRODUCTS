import 'dart:io';
import 'package:background_downloader/background_downloader.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../config/api_config.dart';
import '../services/storage_service.dart';

class FileDownloadHelper {
  /// Open the file natively (e.g. Quick Look on iOS) or fallback to system Share sheet.
  static Future<void> openOrShareFile(String filePath) async {
    try {
      final opened = await FileDownloader().openFile(filePath: filePath);
      if (!opened) {
        await Share.shareXFiles([XFile(filePath)]);
      }
    } catch (e) {
      debugPrint('Error opening file: $e, falling back to share sheet');
      try {
        await Share.shareXFiles([XFile(filePath)]);
      } catch (shareErr) {
        debugPrint('Error sharing file: $shareErr');
      }
    }
  }

  /// Downloads a file, handles platform-specific storage locations (Android Downloads vs iOS Documents),
  /// and displays appropriate user feedback with an "Open" action.
  static Future<bool> downloadFile({
    required BuildContext context,
    required String url,
    required String fileName,
    void Function(double progress)? onProgress,
    Map<String, String>? headers,
    String? token,
  }) async {
    var cleanUrl = url.trim();
    if (cleanUrl.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Terms PDF is not available at the moment.')),
        );
      }
      return false;
    }

    // Prepend base URL if relative path
    if (!cleanUrl.startsWith('http://') && !cleanUrl.startsWith('https://')) {
      final base = ApiConfig.baseUrl.endsWith('/')
          ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
          : ApiConfig.baseUrl;
      cleanUrl = cleanUrl.startsWith('/') ? '$base$cleanUrl' : '$base/$cleanUrl';
    }

    // Sanitize fileName to prevent invalid filesystem characters & path separators
    String sanitizedFileName = fileName.trim();
    if (sanitizedFileName.contains('/') || sanitizedFileName.contains('\\')) {
      sanitizedFileName = sanitizedFileName.split(RegExp(r'[/\\]')).last;
    }
    sanitizedFileName = sanitizedFileName.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_').trim();
    if (sanitizedFileName.isEmpty || sanitizedFileName == '.pdf') {
      sanitizedFileName = 'TermsOfService.pdf';
    } else if (!sanitizedFileName.toLowerCase().endsWith('.pdf')) {
      sanitizedFileName = '$sanitizedFileName.pdf';
    }

    // Check auth token
    final effectiveToken = token ??
        ApiConfig.authToken ??
        await StorageService().getString('auth_token');

    // Do NOT send Authorization header if URL is an AWS S3 / Cloud presigned URL,
    // as S3 will reject requests having both query-string signature and Authorization header.
    final isPresignedOrCloud = cleanUrl.contains('X-Amz-') ||
        cleanUrl.contains('s3.amazonaws.com') ||
        cleanUrl.contains('storage.googleapis.com') ||
        cleanUrl.contains('Signature=');

    final requestHeaders = <String, String>{
      'Accept': 'application/pdf, application/json, */*',
      if (!isPresignedOrCloud && effectiveToken != null && effectiveToken.isNotEmpty)
        'Authorization': 'Bearer $effectiveToken',
      ...?headers,
    };

    if (Platform.isIOS) {
      // On iOS: Apple does NOT have a public shared Downloads folder.
      // Direct stream download via Dio / http directly into applicationDocuments
      // guarantees 100% reliable, instant download without nsurlsessiond background daemon failures.
      // With UIFileSharingEnabled and LSSupportsOpeningDocumentsInPlace in Info.plist,
      // files in applicationDocuments appear directly in the iOS "Files" app (On My iPhone -> USC).
      try {
        final docDir = await getApplicationDocumentsDirectory();
        final localFilePath = '${docDir.path}/$sanitizedFileName';

        bool downloadSuccess = false;

        try {
          final dio = Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 60),
              followRedirects: true,
              validateStatus: (status) => status != null && status < 400,
            ),
          );

          await dio.download(
            cleanUrl,
            localFilePath,
            options: Options(headers: requestHeaders),
            onReceiveProgress: (received, total) {
              if (total > 0 && onProgress != null) {
                onProgress(received / total);
              }
            },
          );

          final file = File(localFilePath);
          if (file.existsSync() && file.lengthSync() > 0) {
            downloadSuccess = true;
          }
        } catch (dioError) {
          debugPrint('iOS Dio download failed: $dioError. Trying http fallback.');
        }

        if (!downloadSuccess) {
          try {
            final response = await http.get(Uri.parse(cleanUrl), headers: requestHeaders);
            if (response.statusCode >= 200 &&
                response.statusCode < 300 &&
                response.bodyBytes.isNotEmpty) {
              final file = File(localFilePath);
              await file.writeAsBytes(response.bodyBytes);
              downloadSuccess = true;
            }
          } catch (httpError) {
            debugPrint('iOS http fallback download failed: $httpError');
          }
        }

        if (context.mounted) {
          if (downloadSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('File downloaded successfully to Files!'),
                action: SnackBarAction(
                  label: 'Open',
                  textColor: Colors.white,
                  onPressed: () => openOrShareFile(localFilePath),
                ),
              ),
            );
            return true;
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Download failed. Please check your internet connection and try again.'),
              ),
            );
            return false;
          }
        }
        return downloadSuccess;
      } catch (iosErr) {
        debugPrint('iOS download top-level error: $iosErr');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Download failed: $iosErr')),
          );
        }
        return false;
      }
    } else {
      // On Android and other platforms:
      // Use FileDownloader so it can move to Android's public Downloads directory
      // via MediaStore (moveToSharedStorage).
      TaskStatus? status;
      String? localFilePath;
      DownloadTask? task;

      try {
        task = DownloadTask(
          url: cleanUrl,
          filename: sanitizedFileName,
          headers: requestHeaders,
          updates: Updates.progress,
          retries: 3,
          baseDirectory: BaseDirectory.applicationDocuments,
        );

        final result = await FileDownloader().download(
          task,
          onProgress: (progress) {
            if (progress >= 0.0 && progress <= 1.0 && onProgress != null) {
              onProgress(progress);
            }
          },
        );

        status = result.status;
        if (status == TaskStatus.complete) {
          localFilePath = await task.filePath();
        }
      } catch (e) {
        debugPrint('Android FileDownloader error: $e. Attempting direct fallback.');
      }

      // Fallback for Android using Dio if background_downloader failed
      if (status != TaskStatus.complete ||
          localFilePath == null ||
          !File(localFilePath).existsSync()) {
        try {
          final docDir = await getApplicationDocumentsDirectory();
          final fallbackPath = '${docDir.path}/$sanitizedFileName';
          await Dio().download(
            cleanUrl,
            fallbackPath,
            options: Options(headers: requestHeaders),
            onReceiveProgress: (received, total) {
              if (total > 0 && onProgress != null) {
                onProgress(received / total);
              }
            },
          );
          if (File(fallbackPath).existsSync() && File(fallbackPath).lengthSync() > 0) {
            localFilePath = fallbackPath;
            status = TaskStatus.complete;
          }
        } catch (dioError) {
          debugPrint('Android Dio fallback download failed: $dioError');
        }
      }

      if (!context.mounted) return status == TaskStatus.complete;

      if (status == TaskStatus.complete && localFilePath != null) {
        if (Platform.isAndroid && task != null) {
          final dest = await FileDownloader().moveToSharedStorage(
            task,
            SharedStorage.downloads,
          );

          final targetPath = dest ?? localFilePath;
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  dest != null
                      ? 'File downloaded successfully to Downloads folder!'
                      : 'File downloaded successfully!',
                ),
                action: SnackBarAction(
                  label: 'Open',
                  textColor: Colors.white,
                  onPressed: () => openOrShareFile(targetPath),
                ),
              ),
            );
          }
          return true;
        } else {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('File downloaded successfully!'),
                action: SnackBarAction(
                  label: 'Open',
                  textColor: Colors.white,
                  onPressed: () => openOrShareFile(localFilePath!),
                ),
              ),
            );
          }
          return true;
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Download failed with status: ${status ?? 'unknown'}'),
            ),
          );
        }
        return false;
      }
    }
  }
}

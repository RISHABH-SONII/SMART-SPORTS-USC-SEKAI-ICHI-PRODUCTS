import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/network_client.dart';
import '../../core/utils/file_download_helper.dart';
import '../../core/widgets/loading_widget.dart';
import '../../shared/models/stripe_onboarding_manual_model.dart';
import '../widgets/profile_tabs/sub_widgets/stripe_manual_preview_dialog.dart';

/// State providers for tracking Stripe manual download status and progress
final stripeManualIsDownloadingProvider = StateProvider<bool>((ref) => false);
final stripeManualDownloadProgressProvider = StateProvider<double>((ref) => 0.0);

/// Dedicated service for Stripe Onboarding Manual Preview and Download.
/// Fetches the presigned download URL from /api/stripe-onboarding-manual/pdf/download
/// and mirrors the exact Terms of Service preview dialog design and download logic.
class StripeManualDownloadService {
  static final NetworkClient _networkClient = NetworkClient();
  static StripeManualFileItem? _cachedDownloadInfo;
  static DateTime? _cacheTime;

  /// Fetches download payload with pre-signed S3 URL.
  /// Cached for 8 minutes (S3 URLs are signed for 10 minutes).
  static Future<StripeManualFileItem?> fetchDownloadInfo({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedDownloadInfo != null && _cacheTime != null) {
      if (DateTime.now().difference(_cacheTime!).inMinutes < 8 &&
          _cachedDownloadInfo!.url != null &&
          _cachedDownloadInfo!.url!.isNotEmpty) {
        return _cachedDownloadInfo;
      }
    }

    try {
      final response = await _networkClient.get<dynamic>(
        ApiEndpoints.getStripeOnboardingManualPdfDownloadUrl(),
      );

      if (response.success && response.data != null) {
        final rawData = response.data is Map<String, dynamic>
            ? (response.data['data'] ?? response.data)
            : null;
        if (rawData != null && rawData is Map<String, dynamic>) {
          final item = StripeManualFileItem.fromJson(rawData);
          _cachedDownloadInfo = item;
          _cacheTime = DateTime.now();
          return item;
        }
      }
    } catch (e) {
      debugPrint('⚠️ Error fetching Stripe manual download URL: $e');
      rethrow;
    }
    return null;
  }

  /// Preview logic: Fetches S3 URL and displays StripeManualPreviewDialog
  /// with exact Terms of Service design.
  static Future<void> previewManual(BuildContext context) async {
    AppLoader.show(context);

    try {
      final info = await fetchDownloadInfo();
      if (context.mounted) {
        AppLoader.hide(context);
      }

      if (info != null && info.url != null && info.url!.isNotEmpty) {
        if (context.mounted) {
          StripeManualPreviewDialog.show(
            context,
            urlString: info.url!,
            title: 'Document Preview',
          );
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Preview URL is not available.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        AppLoader.hide(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load preview: $e')),
        );
      }
    }
  }

  /// Download logic: Fetches S3 URL and downloads file via FileDownloadHelper,
  /// reporting live progress to [stripeManualDownloadProgressProvider].
  static Future<void> downloadManual(
    BuildContext context, {
    WidgetRef? ref,
    void Function(double progress)? onProgress,
  }) async {
    ref?.read(stripeManualIsDownloadingProvider.notifier).state = true;
    ref?.read(stripeManualDownloadProgressProvider.notifier).state = 0.0;

    try {
      final info = await fetchDownloadInfo();

      if (info != null && info.url != null && info.url!.isNotEmpty) {
        final fileName = info.name.isNotEmpty
            ? info.name
            : 'Stripe-Onboarding-Vendor.pdf';

        if (context.mounted) {
          await FileDownloadHelper.downloadFile(
            context: context,
            url: info.url!,
            fileName: fileName,
            onProgress: (progress) {
              ref
                  ?.read(stripeManualDownloadProgressProvider.notifier)
                  .state = progress;
              onProgress?.call(progress);
            },
          );
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Download URL is not available.')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    } finally {
      ref?.read(stripeManualIsDownloadingProvider.notifier).state = false;
      ref?.read(stripeManualDownloadProgressProvider.notifier).state = 0.0;
    }
  }
}

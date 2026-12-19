import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/circular_back_button.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/version_card.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/shared/providers/terms_of_service_provider.dart';
import 'package:smart_sports/core/utils/app_date_utils.dart';
import 'package:smart_sports/core/network/network_client.dart';
import 'package:smart_sports/core/config/api_config.dart';
import 'package:smart_sports/core/utils/file_download_helper.dart';

import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:shimmer/shimmer.dart';
import 'package:background_downloader/background_downloader.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

class TermsOfServiceScreen extends ConsumerStatefulWidget {
  const TermsOfServiceScreen({super.key});

  @override
  ConsumerState<TermsOfServiceScreen> createState() =>
      _TermsOfServiceScreenState();
}

class _TermsOfServiceScreenState extends ConsumerState<TermsOfServiceScreen> {
  bool _isDownloading = false;
  double _downloadProgress = 0.0;

  Future<void> _downloadFile(String url, String fileName) async {
    setState(() {
      _isDownloading = true;
      _downloadProgress = 0.0;
    });

    try {
      await FileDownloadHelper.downloadFile(
        context: context,
        url: url,
        fileName: fileName,
        onProgress: (progress) {
          if (mounted) {
            setState(() {
              _downloadProgress = progress;
            });
          }
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Download failed: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
        });
      }
    }
  }

  void _showPreviewDialog(String urlString) {
    if (urlString.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) => _PreviewDialog(urlString: urlString),
    );
  }

  Widget _buildShimmerCard() {
    return Container(
      padding: EdgeInsets.only(top: 8.h, right: 7.w, bottom: 8.h, left: 7.w),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title (16.sp)
            Container(width: 100.w, height: 18.h, color: Colors.white),
            SizedBox(height: 8.h),

            // Dates Row
            Row(
              children: [
                Container(
                  width: 65.w,
                  height: 14.h,
                  color: Colors.white,
                ), // 'From Date'
                SizedBox(width: 8.w),
                Expanded(
                  child: Container(
                    height: 24.h, // Approx height of date container
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Container(
                  width: 50.w,
                  height: 14.h,
                  color: Colors.white,
                ), // 'To Date'
                SizedBox(width: 8.w),
                Expanded(
                  child: Container(
                    height: 24.h, // Approx height of date container
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),

            // Subtitle 'Current File' (14.sp)
            Container(width: 80.w, height: 16.h, color: Colors.white),
            SizedBox(height: 6.h),

            // File info
            Row(
              children: [
                // Icon (40.sp)
                Container(
                  width: 40.sp,
                  height: 40.sp,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        height: 16.h,
                        color: Colors.white,
                      ), // 14.sp filename
                      SizedBox(height: 4.h),
                      Container(
                        width: 180.w,
                        height: 14.h,
                        color: Colors.white,
                      ), // 12.sp upload date
                      SizedBox(height: 2.h),
                      Container(
                        width: 60.w,
                        height: 12.h,
                        color: Colors.white,
                      ), // 10.sp size
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 4.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: Colors.white),
                    ),
                    child: Center(
                      child: Container(
                        width: 60.w,
                        height: 14.h,
                        color: Colors.white,
                      ), // Text
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: 4.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: Colors.white),
                    ),
                    child: Center(
                      child: Container(
                        width: 60.w,
                        height: 14.h,
                        color: Colors.white,
                      ), // Text
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final termsAsync = ref.watch(termsOfServiceProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFEDF3F7),
      appBar: const CustomAppBar(
        title: 'Terms of Services',
        uppercaseTitle: false,
        backgroundColor: Color(0xFFEDF3F7),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 1),
                    gradient: AppTheme
                        .userCardGradient, // using card background gradient from apptheme
                    borderRadius: BorderRadius.circular(8.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header
                      Container(
                        width: double.infinity,
                        height: 29.h,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: AppTheme.darkNavyGradient,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(8.r),
                            topRight: Radius.circular(8.r),
                          ),
                        ),
                        child: Text(
                          'Terms of Services',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      // List of Versions
                      Expanded(
                        child: ListView(
                          padding: EdgeInsets.all(8.r),
                          children: [
                            termsAsync.when(
                              data: (terms) {
                                if (terms == null) {
                                  return const Center(
                                    child: Text('No terms available.'),
                                  );
                                }

                                // Format dates and sizes
                                String formattedUploadedDate =
                                    AppDateUtils.formatGlobalDateString(
                                      ref,
                                      terms.pdfUploadedAt,
                                    );

                                final sizeInKB = (terms.pdfSize / 1024)
                                    .toStringAsFixed(0);

                                return VersionCard(
                                  version: 'Version ${terms.version}',
                                  fromDate: AppDateUtils.formatGlobalDateString(
                                    ref,
                                    terms.fromDate,
                                  ),
                                  toDate: terms.toDate != null
                                      ? AppDateUtils.formatGlobalDateString(
                                          ref,
                                          terms.toDate,
                                        )
                                      : null,
                                  fileName: terms.pdfOriginalName.isNotEmpty
                                      ? terms.pdfOriginalName
                                      : (terms.pdfName.isNotEmpty
                                          ? terms.pdfName
                                          : 'TermsOfService.pdf'),
                                  uploadedAt: formattedUploadedDate,
                                  fileSize: '$sizeInKB KB',
                                  isDownloading: _isDownloading,
                                  downloadProgress: _downloadProgress,
                                  onPreview: () {
                                    final urlString = terms.pdfUrl.isNotEmpty
                                        ? terms.pdfUrl
                                        : (terms.docUrl ?? '');
                                    if (urlString.isNotEmpty) {
                                      _showPreviewDialog(urlString);
                                    }
                                  },
                                  onDownload: () {
                                    final url = terms.pdfUrl.isNotEmpty
                                        ? terms.pdfUrl
                                        : (terms.docUrl ?? '');
                                    final fileName = terms.pdfOriginalName.isNotEmpty
                                        ? terms.pdfOriginalName
                                        : (terms.pdfName.isNotEmpty
                                            ? terms.pdfName
                                            : 'TermsOfService.pdf');
                                    _downloadFile(url, fileName);
                                  },
                                );
                              },
                              loading: () => _buildShimmerCard(),
                              error: (e, st) {
                                String msg = 'Something went wrong';
                                if (e is ApiException) {
                                  msg = e.message;
                                } else {
                                  msg = e.toString();
                                }
                                return Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(16.r),
                                    child: Text(
                                      msg,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.poppins(
                                        fontSize: 14.sp,
                                        color: Colors.red.shade700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }
}

class _PreviewDialog extends StatefulWidget {
  final String urlString;
  const _PreviewDialog({required this.urlString});

  @override
  State<_PreviewDialog> createState() => _PreviewDialogState();
}

class _PreviewDialogState extends State<_PreviewDialog> {
  WebViewController? _controller;
  bool _isLoading = true;
  late final bool _isPdf;

  @override
  void initState() {
    super.initState();
    final urlLower = widget.urlString.toLowerCase();
    _isPdf = urlLower.contains('.pdf');

    if (!_isPdf) {
      final isWordDoc = urlLower.contains('.doc');

      // Microsoft Office viewer is much more reliable for Word files.
      // Google Docs viewer is used for other files.
      final viewerUrl = isWordDoc
          ? 'https://view.officeapps.live.com/op/embed.aspx?src=${Uri.encodeComponent(widget.urlString)}'
          : 'https://docs.google.com/gview?embedded=true&url=${Uri.encodeComponent(widget.urlString)}';

      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (String url) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
              }
            },
            onWebResourceError: (WebResourceError error) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
              }
            },
          ),
        )
        ..loadRequest(Uri.parse(viewerUrl));
    } else {
      _isLoading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: EdgeInsets.all(15.w),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: double.infinity,
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            Container(
              height: 38.h,
              color: const Color(0xFF2E3E5C), // App theme dark blue
              padding: EdgeInsets.symmetric(horizontal: 15.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Document Preview',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: Colors.white, size: 20.r),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isPdf
                  ? SfPdfViewer.network(
                      widget.urlString,
                      enableDoubleTapZooming: true,
                    )
                  : Stack(
                      children: [
                        if (_controller != null)
                          WebViewWidget(controller: _controller!),
                        if (_isLoading)
                          const Center(child: CircularProgressIndicator()),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

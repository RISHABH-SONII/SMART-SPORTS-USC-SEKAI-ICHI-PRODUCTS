import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Document Preview Dialog matching Terms of Service preview dialog exactly:
/// - Same 38.h height dark blue header (#2E3E5C)
/// - Same rounded corner dialog (8.r) with antiAlias clipping
/// - Same height (85% of screen height)
/// - SfPdfViewer.network with double tap zooming + Word/Doc fallback via WebView
class StripeManualPreviewDialog extends StatefulWidget {
  final String urlString;
  final String title;

  const StripeManualPreviewDialog({
    super.key,
    required this.urlString,
    this.title = 'Document Preview',
  });

  static Future<void> show(
    BuildContext context, {
    required String urlString,
    String title = 'Document Preview',
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StripeManualPreviewDialog(
        urlString: urlString,
        title: title,
      ),
    );
  }

  @override
  State<StripeManualPreviewDialog> createState() =>
      _StripeManualPreviewDialogState();
}

class _StripeManualPreviewDialogState extends State<StripeManualPreviewDialog> {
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
      final viewerUrl = isWordDoc
          ? 'https://view.officeapps.live.com/op/embed.aspx?src=${Uri.encodeComponent(widget.urlString)}'
          : 'https://docs.google.com/gview?embedded=true&url=${Uri.encodeComponent(widget.urlString)}';

      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (String url) {
              if (mounted) {
                setState(() => _isLoading = false);
              }
            },
            onWebResourceError: (WebResourceError error) {
              if (mounted) {
                setState(() => _isLoading = false);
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
            // Dark blue header matching Terms of Service screen
            Container(
              height: 38.h,
              color: const Color(0xFF2E3E5C),
              padding: EdgeInsets.symmetric(horizontal: 15.w),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.title,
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


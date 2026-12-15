import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:webview_flutter/webview_flutter.dart';

class StripeOnboardingWebViewScreen extends StatefulWidget {
  final String url;

  const StripeOnboardingWebViewScreen({
    super.key,
    required this.url,
  });

  @override
  State<StripeOnboardingWebViewScreen> createState() =>
      _StripeOnboardingWebViewScreenState();
}

class _StripeOnboardingWebViewScreenState
    extends State<StripeOnboardingWebViewScreen> {
  late final WebViewController _controller;
  String? _errorMessage;
  String? _currentUrl;
  bool _isOnboardingSuccess = false;
  bool _isSuccessHandled = false;
  bool _isLoadingRedirectResponse = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            debugPrint('Stripe Onboarding Navigation Request: ${request.url}');
            if (!_isOnboardingSuccess &&
                _isBackendReturnUrl(request.url) &&
                mounted) {
              setState(() {
                _isLoadingRedirectResponse = true;
                _errorMessage = null;
              });
            }
            // Allow redirect URLs to load so backend receives the request and returns JSON
            return NavigationDecision.navigate;
          },
          onPageStarted: (String url) {
            debugPrint('Stripe Onboarding Page Started: $url');
            _currentUrl = url;
            if (!_isOnboardingSuccess &&
                _isBackendReturnUrl(url) &&
                mounted) {
              setState(() {
                _isLoadingRedirectResponse = true;
                _errorMessage = null;
              });
            }
          },
          onPageFinished: (String url) async {
            debugPrint('Stripe Onboarding Page Finished: $url');
            _currentUrl = url;
            if (_isSuccessHandled) return;

            try {
              final result = await _controller.runJavaScriptReturningResult(
                "document.body ? (document.body.innerText || document.body.textContent || '') : (document.documentElement ? (document.documentElement.innerText || document.documentElement.textContent || '') : '')",
              );
              final bodyText = _normalizeJsResult(result);
              debugPrint('Stripe Onboarding Page Content: $bodyText');

              if (_isSuccessJsonResponse(bodyText)) {
                _handleOnboardingSuccess();
                return;
              }

              final errorMsg = _extractErrorJsonMessage(url, bodyText);
              if (errorMsg != null && mounted) {
                setState(() {
                  _isLoadingRedirectResponse = false;
                  _errorMessage = errorMsg;
                });
                return;
              }
            } catch (e) {
              debugPrint('Stripe Onboarding JS check error: $e');
            }

            if (mounted && _isLoadingRedirectResponse) {
              setState(() {
                _isLoadingRedirectResponse = false;
              });
            }
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('Stripe Onboarding WebView Error: ${error.description}');
            if (!_isOnboardingSuccess && mounted) {
              setState(() {
                _isLoadingRedirectResponse = false;
                if (error.isForMainFrame ?? true) {
                  _errorMessage = error.description;
                }
              });
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
  }

  String? _extractErrorJsonMessage(String url, String bodyText) {
    final map = _tryDecodeJsonMap(bodyText);
    if (map != null) {
      final status = map['status']?.toString().toLowerCase().trim();
      final success = map['success'];
      final isExplicitFailure = success == false ||
          success == 0 ||
          success == 'false' ||
          status == 'error' ||
          status == 'failed' ||
          status == 'fail' ||
          map.containsKey('error');

      if (isExplicitFailure) {
        final msg = (map['message'] ?? map['error'])?.toString().trim();
        return (msg != null && msg.isNotEmpty)
            ? msg
            : 'Unable to complete Stripe verification. Please try again.';
      }
    }

    if (_isBackendReturnUrl(url)) {
      final lower = bodyText.toLowerCase();
      if (lower.contains('internal server error') ||
          lower.contains('server error') ||
          lower.contains('500') ||
          lower.contains('502') ||
          lower.contains('503')) {
        return 'Server encountered an error while completing Stripe onboarding. Please try again.';
      }
      if (bodyText.trim().isNotEmpty) {
        return 'Unable to verify Stripe onboarding response. Please try again.';
      }
    }
    return null;
  }

  void _retryOnboarding() {
    final bool isBackend =
        _currentUrl != null && _isBackendReturnUrl(_currentUrl!);
    setState(() {
      _errorMessage = null;
      _isLoadingRedirectResponse = true;
    });
    if (isBackend) {
      _controller.reload();
    } else {
      _controller.loadRequest(Uri.parse(widget.url));
    }
  }

  bool _isBackendReturnUrl(String url) {
    if (url.isEmpty || url == 'about:blank') return false;
    final lower = url.toLowerCase();
    return lower.contains('sekai-ichi.com') ||
        lower.contains('usportconnect.com') ||
        lower.contains('/stripe/onboarding/');
  }

  String _normalizeJsResult(Object result) {
    final raw = result.toString().trim();
    if (raw.isEmpty || raw == 'null') return '';
    if (raw.startsWith('"') && raw.endsWith('"')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is String) return decoded.trim();
      } catch (_) {}
    }
    return raw;
  }

  Map<String, dynamic>? _tryDecodeJsonMap(String text) {
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}

    // Handle Chromium JSON viewer prefix/suffix text (e.g. "Pretty-print\n{...}")
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start != -1 && end > start) {
      try {
        final decoded = jsonDecode(text.substring(start, end + 1));
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
    }
    return null;
  }

  bool _isSuccessJsonResponse(String bodyText) {
    if (bodyText.isEmpty) return false;

    final map = _tryDecodeJsonMap(bodyText);
    if (map != null) {
      final status = map['status']?.toString().toLowerCase().trim();
      final success = map['success'];
      final message = map['message']?.toString().toLowerCase() ?? '';
      return status == 'success' ||
          success == true ||
          success == 1 ||
          success == 'true' ||
          message.contains('stripe onboarding completed');
    }

    final lower = bodyText.toLowerCase();
    return lower.contains('stripe onboarding completed') ||
        (lower.contains('"status"') &&
            lower.contains('"success"') &&
            (lower.contains('onboarding') || lower.contains('message')));
  }

  void _handleOnboardingSuccess() {
    if (_isSuccessHandled || !mounted) return;
    _isSuccessHandled = true;

    setState(() {
      _isOnboardingSuccess = true;
      _isLoadingRedirectResponse = false;
      _errorMessage = null;
    });

    // Auto-pop back to caller screen after brief display
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    });
  }

  Widget _buildSuccessView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80.r,
              height: 80.r,
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                    blurRadius: 16,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Icon(
                Icons.check_circle_rounded,
                color: const Color(0xFF2E7D32),
                size: 48.r,
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              'Onboarding Completed',
              style: GoogleFonts.poppins(
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF2E3E5C),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              'Your Stripe account has been connected successfully.\nReturning to the app...',
              style: GoogleFonts.poppins(
                fontSize: 13.sp,
                color: Colors.grey.shade600,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 24.h),
            SizedBox(
              width: 24.r,
              height: 24.r,
              child: const CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Color(0xFF2E3E5C),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28.w),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 28.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76.r,
                height: 76.r,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE53935).withValues(alpha: 0.14),
                      blurRadius: 16,
                      spreadRadius: 3,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  color: const Color(0xFFD32F2F),
                  size: 42.r,
                ),
              ),
              SizedBox(height: 18.h),
              Text(
                'Stripe Onboarding Failed',
                style: GoogleFonts.poppins(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF2E3E5C),
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8.h),
              Text(
                _errorMessage ?? 'Something went wrong. Please try again.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF475569),
                  height: 1.4,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'We could not complete your Stripe verification right now. You can retry or go back.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 11.5.sp,
                  color: Colors.grey.shade500,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 24.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.of(context).pop(_isOnboardingSuccess),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2E3E5C),
                        side: const BorderSide(
                          color: Color(0xFFCBD5E1),
                          width: 1.3,
                        ),
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        'Back',
                        style: GoogleFonts.poppins(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _retryOnboarding,
                      icon: Icon(Icons.refresh_rounded, size: 17.r),
                      label: Text(
                        'Retry',
                        style: GoogleFonts.poppins(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E3E5C),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: CustomAppBar(
          title: 'STRIPE ONBOARDING',
          onBackTap: () => Navigator.of(context).pop(_isOnboardingSuccess),
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_isLoadingRedirectResponse &&
                !_isOnboardingSuccess &&
                _errorMessage == null)
              Positioned.fill(
                child: Container(
                  color: Colors.white,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        color: Color(0xFF2E3E5C),
                      ),
                      SizedBox(height: 14.h),
                      Text(
                        'Completing Stripe verification...',
                        style: GoogleFonts.poppins(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF2E3E5C),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_errorMessage != null && !_isOnboardingSuccess)
              Positioned.fill(
                child: Container(
                  color: Colors.white,
                  child: _buildErrorView(),
                ),
              ),
            if (_isOnboardingSuccess)
              Positioned.fill(
                child: Container(
                  color: Colors.white,
                  child: _buildSuccessView(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

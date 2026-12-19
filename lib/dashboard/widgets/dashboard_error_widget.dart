import 'package:flutter/material.dart';

class DashboardErrorWidget extends StatelessWidget {
  final Object? error;
  final VoidCallback? onRetry;
  final double height;
  final String title;

  const DashboardErrorWidget({
    super.key,
    this.error,
    this.onRetry,
    this.height = 320,
    this.title = 'Unable to Load Data',
  });

  String _cleanErrorMessage(String raw) {
    var msg = raw.trim();
    // Strip common exception prefixes
    msg = msg.replaceAll(RegExp(r'^Exception:\s*'), '');
    msg = msg.replaceAll(RegExp(r'^Error:\s*'), '');
    msg = msg.replaceAll(RegExp(r'^Failed to load [^:]*:\s*'), '');
    msg = msg.replaceAll(RegExp(r'^Request error:\s*'), '');
    msg = msg.replaceAll(RegExp(r'^ApiException:\s*'), '');

    final lower = msg.toLowerCase();
    if (lower.contains('no internet') ||
        lower.contains('socketexception') ||
        lower.contains('network') ||
        lower.contains('failed host lookup')) {
      return 'Please check your internet connection and try again.';
    }
    if (lower.contains('timed out') || lower.contains('timeout')) {
      return 'The connection timed out. Please try again.';
    }
    if (lower.contains('unauthorized') || lower.contains('401')) {
      return 'Session expired. Please log in again.';
    }
    if (msg.isEmpty) {
      return 'Something went wrong while fetching data. Please try again.';
    }
    return msg;
  }

  bool _isNetworkError(String raw) {
    final lower = raw.toLowerCase();
    return lower.contains('no internet') ||
        lower.contains('socketexception') ||
        lower.contains('network') ||
        lower.contains('failed host lookup') ||
        lower.contains('connection');
  }

  @override
  Widget build(BuildContext context) {
    final rawError = error?.toString() ?? '';
    final isNetwork = _isNetworkError(rawError);
    final displayMessage = _cleanErrorMessage(rawError);
    final displayTitle = isNetwork ? 'Connection Problem' : title;

    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Icon container with soft circular navy styling
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFF22284F).withOpacity(0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF22284F).withOpacity(0.12),
                  width: 1.5,
                ),
              ),
              child: Icon(
                isNetwork ? Icons.wifi_off_rounded : Icons.cloud_off_rounded,
                color: const Color(0xFF22284F),
                size: 26,
              ),
            ),
            const SizedBox(height: 14),

            // Title
            Text(
              displayTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),

            // Subtitle
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                displayMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Montserrat',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Retry Button
            if (onRetry != null)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onRetry,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF22284F).withOpacity(0.25),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.refresh_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Try Again',
                          style: TextStyle(
                            fontFamily: 'Montserrat',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

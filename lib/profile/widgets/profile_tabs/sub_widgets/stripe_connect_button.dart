import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

/// Reusable pill button for Stripe Connection status:
/// - If [isConnected] is true: Vivid green "Connected" badge (matches Screenshot 1).
/// - If [isConnected] is false: Blue "Connect Stripe" button (matches Screenshot 2).
/// - If [isLoading] is true: Shows rotating loader inside button.
class StripeConnectButton extends StatelessWidget {
  final bool isConnected;
  final bool isLoading;
  final VoidCallback? onConnect;
  final double? fontSize;
  final EdgeInsetsGeometry? padding;

  const StripeConnectButton({
    super.key,
    required this.isConnected,
    this.isLoading = false,
    this.onConnect,
    this.fontSize,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    if (isConnected) {
      // Green "Connected" badge (Exact Screenshot 1)
      return Container(
        padding: padding ?? EdgeInsets.symmetric(horizontal: 16.w, vertical: 5.5.h),
        decoration: BoxDecoration(
          color: AppTheme.connectGreen,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: Colors.white, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 4,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          'Connected',
          style: GoogleFonts.nunitoSans(
            fontSize: fontSize ?? 10.5.sp,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            height: 1.0,
            letterSpacing: 0,
          ),
        ),
      );
    }

    // Blue "Connect Stripe" button with shadow around the whole button
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.actionBlue,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: Colors.white, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 4,
              offset: const Offset(0, 4),
            ),
          ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isLoading ? null : onConnect,
          borderRadius: BorderRadius.circular(20.r),
          child: Padding(
            padding: padding ?? EdgeInsets.symmetric(horizontal: 16.w, vertical: 5.5.h),
            child: isLoading
                ? SizedBox(
                    width: 12.r,
                    height: 12.r,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    'Connect Stripe',
                    style: GoogleFonts.nunitoSans(
                      fontSize: fontSize ?? 10.5.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      height: 1.0,
                      letterSpacing: 0,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';

/// Reusable pill button for "Skip" action in Stripe Onboarding:
/// Supports both muted silver/slate style (Club branches) and vivid blue gradient style (Standard role).
class StripeSkipButton extends StatelessWidget {
  final bool isSkipped;
  final VoidCallback? onSkip;
  final double? fontSize;
  final EdgeInsetsGeometry? padding;
  final bool useBlueStyle;
  final String? label;

  const StripeSkipButton({
    super.key,
    this.isSkipped = false,
    this.onSkip,
    this.fontSize,
    this.padding,
    this.useBlueStyle = false,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveLabel = label ?? (useBlueStyle ? 'SKIP' : 'Skip');

    return Container(
      decoration: BoxDecoration(
        color: useBlueStyle
            ? (isSkipped ? const Color(0xFF1565C0) : AppTheme.actionBlue)
            : (isSkipped ? const Color(0xFF78909C) : const Color(0xFFB0BEC5)),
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
          onTap: onSkip,
          borderRadius: BorderRadius.circular(20.r),
          child: Padding(
            padding: padding ??
                EdgeInsets.symmetric(horizontal: 16.w, vertical: 5.5.h),
            child: Text(
              effectiveLabel,
              style: GoogleFonts.nunitoSans(
                fontSize: fontSize ?? 10.5.sp,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1.0,
                letterSpacing: useBlueStyle ? 0.3 : 0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}



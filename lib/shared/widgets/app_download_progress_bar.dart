import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';

/// Reusable download progress bar styled with AppTheme button gradient.
/// In-place morphing replaces download buttons seamlessly without layout jitter.
/// [showText] can be set to false for narrow buttons (e.g. TermsInlineCard).
class AppDownloadProgressBar extends StatelessWidget {
  final double progress;
  final double? height;
  final double? borderRadius;
  final Color? borderColor;
  final Color? backgroundColor;
  final LinearGradient gradient;
  final bool showText;

  const AppDownloadProgressBar({
    super.key,
    required this.progress,
    this.height,
    this.borderRadius,
    this.borderColor,
    this.backgroundColor,
    this.gradient = AppTheme.darkNavyGradient,
    this.showText = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveHeight = height ?? 26.h;
    final effectiveRadius = borderRadius ?? 5.r;
    final percent = (progress * 100).clamp(0, 100).toInt();
    final isHalfwayOrMore = progress >= 0.45;

    return Container(
      height: effectiveHeight,
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(
          color: borderColor ?? const Color(0xFF475569),
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          // Animated progress fill using AppTheme button gradient
          if (progress > 0)
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  gradient: gradient,
                ),
              ),
            ),
          // Center content: Spinner (+ optional Percentage text)
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: (effectiveHeight * 0.45).clamp(11.0, 16.0).r,
                  height: (effectiveHeight * 0.45).clamp(11.0, 16.0).r,
                  child: CircularProgressIndicator(
                    value: progress > 0 ? progress : null,
                    strokeWidth: 2.0,
                    color: isHalfwayOrMore
                        ? Colors.white
                        : const Color(0xFF1A2B4C),
                  ),
                ),
                if (showText) ...[
                  SizedBox(width: 6.w),
                  Text(
                    progress > 0 ? '$percent%' : 'Downloading...',
                    style: GoogleFonts.nunitoSans(
                      fontSize: (effectiveHeight * 0.42).clamp(9.5, 12.0).sp,
                      fontWeight: FontWeight.w700,
                      color: isHalfwayOrMore
                          ? Colors.white
                          : const Color(0xFF1A2B4C),
                      height: 1.0,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

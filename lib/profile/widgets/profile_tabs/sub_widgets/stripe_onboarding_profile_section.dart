import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import '../../../../shared/providers/stripe_onboarding_manual_provider.dart';
import '../../../services/stripe_manual_download_service.dart';
import 'club_stripe_onboarding_card.dart';
import 'standard_stripe_onboarding_card.dart';

/// Complete Stripe Onboarding Section for Profile -> Bank Details / Payment & Financials Tab.
/// Matches Image 1 layout:
/// - Dark Navy horizontal line with Left-Aligned "Stripe Details" pill badge.
/// - Crisp white card with exact spacing.
/// - Dynamic PDF metadata fetched from /api/stripe-onboarding-manual API.
/// - Bottom Dark Navy horizontal line with Left-Aligned "Bank Details" pill badge.
class StripeOnboardingProfileSection extends ConsumerWidget {
  final bool isClubRole;
  final bool isConnected;
  final bool isLoading;
  final VoidCallback? onConnect;
  final List<ClubBranchStripeItem> clubBranches;
  final StripeBranchPaymentMethod clubPaymentMethod;
  final ValueChanged<StripeBranchPaymentMethod>? onClubMethodChanged;
  final void Function(ClubBranchStripeItem branch)? onConnectClubBranch;
  final VoidCallback? onPreviewManual;
  final VoidCallback? onDownloadManual;
  final String? manualFileName;
  final String? manualUploadDate;
  final String? manualFileSize;

  const StripeOnboardingProfileSection({
    super.key,
    required this.isClubRole,
    this.isConnected = false,
    this.isLoading = false,
    this.onConnect,
    this.clubBranches = const [],
    this.clubPaymentMethod = StripeBranchPaymentMethod.separateAccountForEach,
    this.onClubMethodChanged,
    this.onConnectClubBranch,
    this.onPreviewManual,
    this.onDownloadManual,
    this.manualFileName,
    this.manualUploadDate,
    this.manualFileSize,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final manualAsync = ref.watch(stripeOnboardingManualProvider);
    final isDownloading = ref.watch(stripeManualIsDownloadingProvider);
    final downloadProgress = ref.watch(stripeManualDownloadProgressProvider);
    final pdfItem = manualAsync.value?.pdf;
    final isLoadingManual = manualAsync.isLoading;

    final effectiveFileName =
        manualFileName ??
        (pdfItem != null && pdfItem.name.isNotEmpty
            ? pdfItem.name
            : 'Stripe-Onboarding-Vendor.pdf');

    final effectiveUploadDate =
        manualUploadDate ??
        (pdfItem != null && pdfItem.uploadedAt.isNotEmpty
            ? pdfItem.formattedUploadedDate(ref)
            : 'May 20, 2026  10:30 AM');

    final effectiveFileSize =
        manualFileSize ??
        (pdfItem != null && pdfItem.size > 0
            ? pdfItem.formattedSize
            : '770 KB');

    final VoidCallback effectivePreview =
        onPreviewManual ??
        () => StripeManualDownloadService.previewManual(context);
    final VoidCallback effectiveDownload =
        onDownloadManual ??
        () => StripeManualDownloadService.downloadManual(context, ref: ref);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Section Divider: Dark Navy Line with Left-Aligned "Stripe Details" Badge (Exact Image 1)
        _buildLeftAlignedDividerBadge('Stripe Details'),
        SizedBox(height: 10.h),

        // Stripe Onboarding Card (Club vs Non-Club)
        if (isClubRole)
          ClubStripeOnboardingCard(
            branches: clubBranches,
            selectedMethod: clubPaymentMethod,
            onMethodChanged: onClubMethodChanged,
            onConnectBranch: onConnectClubBranch,
            onPreviewManual: effectivePreview,
            onDownloadManual: effectiveDownload,
            manualFileName: effectiveFileName,
            manualUploadDate: effectiveUploadDate,
            manualFileSize: effectiveFileSize,
            isLoadingManual: isLoadingManual,
            isDownloading: isDownloading,
            downloadProgress: downloadProgress,
          )
        else
          StandardStripeOnboardingCard(
            isConnected: isConnected,
            isLoading: isLoading,
            onConnect: onConnect,
            onPreviewManual: effectivePreview,
            onDownloadManual: effectiveDownload,
            manualFileName: effectiveFileName,
            manualUploadDate: effectiveUploadDate,
            manualFileSize: effectiveFileSize,
            isLoadingManual: isLoadingManual,
            isDownloading: isDownloading,
            downloadProgress: downloadProgress,
          ),

        SizedBox(height: 16.h),

        // Bottom Section Divider: Dark Navy Line with Left-Aligned "Bank Details" Badge
        _buildLeftAlignedDividerBadge('Bank Details'),
        SizedBox(height: 10.h),
      ],
    );
  }

  /// Builds a dark navy horizontal line running across with the pill badge aligned to the left,
  /// matching the exact Figma specifications:
  /// - Background Linear Gradient: #83A4D4 to #B6FBFF
  /// - Border: 0.2px solid Colors/White #FFFFFF
  /// - Drop shadow: X: 0, Y: 4, Blur: 4, Spread: 0, #000000 25%
  /// - True Canvas Inner shadow: X: -2, Y: -2, Blur: 4, Spread: 0, #000000 25%
  Widget _buildLeftAlignedDividerBadge(String text) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          // 1. Dark Navy Horizontal Line running completely across (Full width)
          Container(
            width: double.infinity,
            height: 3.h,
            decoration: const BoxDecoration(
              gradient: AppTheme.sectionDividerLineGradient,
            ),
          ),
          // 2. Left-aligned Pill Badge sitting directly over the line
          Container(
            margin: EdgeInsets.only(left: 18.w),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(50.r),
              boxShadow: const [
                BoxShadow(
                  color: Color(
                    0x40000000,
                  ), // Figma Drop shadow: X: 0, Y: 4, Blur: 4, Spread: 0, 25%
                  offset: Offset(0, 4),
                  blurRadius: 4,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: CustomPaint(
              painter: const _StripeDetailsPillPainter(),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 7.h),
                child: Text(
                  text,
                  style: GoogleFonts.poppins(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                    height: 1.15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// CustomPainter that accurately renders the Figma pill specifications:
/// 1. Linear Gradient background: #83A4D4 -> #B6FBFF
/// 2. True Canvas inner shadows:
///    - Shadow 1: X: -2, Y: -2, Blur: 4, Spread: 0, #000000 25%
///    - Shadow 2: X: 2, Y: 2, Blur: 4, Spread: 0, #000000 18%
/// 3. Hairline border: 0.2px - 0.5px #FFFFFF
class _StripeDetailsPillPainter extends CustomPainter {
  const _StripeDetailsPillPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.height / 2),
    );

    // 1. Base Gradient: #83A4D4 to #B6FBFF
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [Color(0xFF83A4D4), Color(0xFFB6FBFF)],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    // 2. Inner Shadows clipped to rrect
    canvas.save();
    canvas.clipRRect(rrect);

    const sigma = 2.0; // Figma blur 4 / 2.0 = 2.0

    // Figma Inner shadow 1: X: -2, Y: -2, Blur: 4, 25% black
    // When shifted by (-2, -2), the cutout leaves bottom and right inner edges shaded
    final shadowPaint1 = Paint()
      ..color = Colors.black.withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, sigma);
    final path1 = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(20))
      ..addRRect(rrect.shift(const Offset(-2, -2)));
    canvas.drawPath(path1, shadowPaint1);

    // Figma Inner shadow 2: X: 2, Y: 2, Blur: 4, 18% black
    // When shifted by (2, 2), leaves top and left inner edges shaded
    final shadowPaint2 = Paint()
      ..color = Colors.black.withValues(alpha: 0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, sigma);
    final path2 = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(20))
      ..addRRect(rrect.shift(const Offset(2, 2)));
    canvas.drawPath(path2, shadowPaint2);

    canvas.restore();

    // 3. Figma Border: 0.2px All sides Colors/White #FFFFFF
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    canvas.drawRRect(rrect.deflate(0.25), borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

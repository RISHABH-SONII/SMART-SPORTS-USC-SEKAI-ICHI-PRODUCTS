import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_download_progress_bar.dart';

/// Reusable widget for displaying the "Manual For Stripe Onboarding" PDF
/// with document details and [Preview] + [Download] buttons.
/// Styled strictly according to Screenshot 1 & Figma inspection.
class StripeOnboardingManualPdfRow extends StatelessWidget {
  final String fileName;
  final String uploadDate;
  final String fileSize;
  final bool isLoading;
  final bool isDownloading;
  final double downloadProgress;
  final VoidCallback? onPreview;
  final VoidCallback? onDownload;
  final bool compact;

  const StripeOnboardingManualPdfRow({
    super.key,
    this.fileName = 'Stripe-Onboarding-Vendor.pdf',
    this.uploadDate = '',
    this.fileSize = '0 KB',
    this.isLoading = false,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
    this.onPreview,
    this.onDownload,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 520 && !compact;

        if (isWide) {
          // Wide layout (Screenshot 3 style: Doc on Left, Buttons on Right)
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: _buildDocInfo()),
              SizedBox(width: 16.w),
              _buildActionButtons(isWide: true),
            ],
          );
        }

        // Mobile / Stacked layout (Exact Screenshot 1: Doc on top, Buttons below)
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDocInfo(),
            SizedBox(height: 12.h),
            _buildActionButtons(isWide: false),
          ],
        );
      },
    );
  }

  Widget _buildDocInfo() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Red PDF Document Icon (matches Image 1)
        SvgPicture.asset(
          'assets/icons/pdf_icon.svg',
          width: 40.r,
          height: 40.r,
        ),
        SizedBox(width: 10.w),
        // File Title & Metadata (matches Image 1 & Figma)
        Expanded(
          child: isLoading
              ? _buildShimmerDocInfo()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      fileName,
                      style: GoogleFonts.nunitoSans(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF333333),
                        height: 1.2,
                        letterSpacing: 0,
                      ),
                      softWrap: true,
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      'uploaded on: $uploadDate',
                      style: GoogleFonts.nunitoSans(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF333333),
                        height: 1.25,
                        letterSpacing: 0,
                      ),
                      softWrap: true,
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      'size: $fileSize',
                      style: GoogleFonts.nunitoSans(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF333333),
                        height: 1.2,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildShimmerDocInfo() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 140.w,
            height: 12.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
          SizedBox(height: 4.h),
          Container(
            width: 180.w,
            height: 11.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
          SizedBox(height: 4.h),
          Container(
            width: 70.w,
            height: 10.h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4.r),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons({required bool isWide}) {
    final previewBtn = _buildOutlinedButton(
      icon: Icons.visibility_outlined,
      label: 'Preview',
      onTap: onPreview ?? () {},
    );

    final downloadWidget = isDownloading
        ? _buildDownloadProgressBar()
        : _buildOutlinedButton(
            icon: Icons.file_download_outlined,
            label: 'Download',
            onTap: onDownload ?? () {},
          );

    if (isWide) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 110.w, child: previewBtn),
          SizedBox(width: 10.w),
          SizedBox(width: 110.w, child: downloadWidget),
        ],
      );
    }

    // Stacked mobile row: Fill 149px each, 5px gap as specified in Figma screenshot
    return Row(
      children: [
        Expanded(child: previewBtn),
        SizedBox(width: 8.w),
        Expanded(child: downloadWidget),
      ],
    );
  }

  /// Live download progress indicator replacing the button cleanly
  /// without changing height (26px) or shifting layout, using AppTheme button gradient.
  Widget _buildDownloadProgressBar() {
    return AppDownloadProgressBar(
      progress: downloadProgress,
      height: 26.h,
      borderRadius: 5.r,
      gradient: AppTheme.darkNavyGradient,
    );
  }

  /// Exactly matches Figma inspect (Screenshot 4 & 5):
  /// - Height: 26px (Hug 26px)
  /// - Radius: 5px
  /// - Border: 1px solid #333333 (or subtle gray border)
  /// - Padding: Top 5px, Bottom 5px, Left 10px, Right 10px
  /// - Gap: 5px between icon and label
  Widget _buildOutlinedButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5.r),
        child: Container(
          height: 26.h,
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(5.r),
            border: Border.all(
              color: const Color(0xFF475569),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14.r,
                color: const Color(0xFF1E293B),
              ),
              SizedBox(width: 5.w), // Figma gap: 5px
              Text(
                label,
                style: GoogleFonts.nunitoSans(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF1E293B),
                  height: 1.0,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

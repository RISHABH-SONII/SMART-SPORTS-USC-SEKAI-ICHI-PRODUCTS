import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'stripe_connect_button.dart';
import 'stripe_onboarding_manual_pdf_row.dart';

/// Standard Stripe Onboarding Card for non-Club roles
/// (Coach, Freelancer, Merchandiser, Corporate, Member).
/// Perfectly matches Screenshot 1:
/// - Single-line "SET UP STRIPE ONBOARDING"
/// - Compact vivid green "Connected" button
/// - "Manual For Stripe Onboarding"
/// - Dynamic PDF metadata from API (Stripe-Onboarding-Vendor.pdf, date, size)
/// - Clean Preview and Download buttons
class StandardStripeOnboardingCard extends StatelessWidget {
  final bool isConnected;
  final bool isLoading;
  final VoidCallback? onConnect;
  final VoidCallback? onPreviewManual;
  final VoidCallback? onDownloadManual;
  final String? manualFileName;
  final String? manualUploadDate;
  final String? manualFileSize;
  final bool isLoadingManual;
  final bool isDownloading;
  final double downloadProgress;

  const StandardStripeOnboardingCard({
    super.key,
    required this.isConnected,
    this.isLoading = false,
    this.onConnect,
    this.onPreviewManual,
    this.onDownloadManual,
    this.manualFileName,
    this.manualUploadDate,
    this.manualFileSize,
    this.isLoadingManual = false,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: Colors.white,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Single-line Title on Left, Status/Action Button on Right
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'SET UP STRIPE ONBOARDING',
                    maxLines: 1,
                    style: GoogleFonts.poppins(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF000000),
                      height: 1.0,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              StripeConnectButton(
                isConnected: isConnected,
                isLoading: isLoading,
                onConnect: onConnect,
              ),
            ],
          ),
          SizedBox(height: 10.h),

          // Subtitle: "Manual for Stripe Onboarding" (Figma: Nunito Sans, Bold 700, 12px, #333333, line height 100%)
          Text(
            'Manual for Stripe Onboarding',
            style: GoogleFonts.nunitoSans(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF333333),
              height: 1.0,
              letterSpacing: 0,
            ),
          ),
          SizedBox(height: 10.h),

          // PDF Document Attachment with Preview and Download (matches Image 1)
          StripeOnboardingManualPdfRow(
            fileName: manualFileName ?? 'Stripe-Onboarding-Vendor.pdf',
            uploadDate: manualUploadDate ?? '',
            fileSize: manualFileSize ?? '0 KB',
            isLoading: isLoadingManual,
            isDownloading: isDownloading,
            downloadProgress: downloadProgress,
            onPreview: onPreviewManual,
            onDownload: onDownloadManual,
          ),
        ],
      ),
    );
  }
}

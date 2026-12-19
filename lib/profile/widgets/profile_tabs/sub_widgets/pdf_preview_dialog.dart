import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

/// App-themed preview dialog for the Stripe Onboarding manual / terms document.
/// Styled according to Smart Sports theme (AppTheme gradients, borders, pill buttons).
class PdfPreviewDialog extends StatelessWidget {
  final String fileName;
  final VoidCallback? onDownload;

  const PdfPreviewDialog({
    super.key,
    required this.fileName,
    this.onDownload,
  });

  static Future<void> show(
    BuildContext context, {
    required String fileName,
    VoidCallback? onDownload,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => PdfPreviewDialog(
        fileName: fileName,
        onDownload: onDownload,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
      child: Container(
        width: 480.w,
        constraints: BoxConstraints(maxHeight: 580.h),
        padding: EdgeInsets.fromLTRB(12.w, 16.h, 12.w, 16.h),
        decoration: BoxDecoration(
          gradient: AppTheme.inactiveTabGradient,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar: Red PDF Icon, Title, and App-themed Circular Close Button
            Row(
              children: [
                Container(
                  width: 32.r,
                  height: 32.r,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Colors.white,
                    size: 18.r,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    fileName,
                    style: GoogleFonts.nunitoSans(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1A2B4C),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Circular Close Button matching app theme
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20.r),
                    child: Container(
                      padding: EdgeInsets.all(4.r),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16.r,
                        color: const Color(0xFF1A2B4C),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),

            // Document Preview Body: Frosted white inner box
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: Colors.white, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 14.h),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Text(
                          'Smart Sports — Stripe Onboarding Manual',
                          style: GoogleFonts.nunitoSans(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1A2B4C),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        '1. Introduction\nSmart Sports uses Stripe Connect to create a Connected Account for platform vendors receiving payouts (Clubs, Coaches, Freelancers, Merchandizers).\n\n'
                        '2. Onboarding Workflow\n• Authenticated vendor starts Stripe account setup.\n• Temporary secure onboarding link is generated.\n• Redirects user to Stripe hosted form.\n• User fills personal, business, and bank payout information.\n• Reviews and clicks "Agree and submit".\n• App verifies onboarding status upon return.\n\n'
                        '3. Requirements\n• Government-issued ID\n• Registered email and phone number\n• Bank Routing & Account Number (or IBAN)\n• Business details\n\n'
                        '4. Support\nFor assistance with verification, please contact support@sekai-ichi.com.',
                        style: GoogleFonts.nunitoSans(
                          fontSize: 12.sp,
                          color: const Color(0xFF334155),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: 16.h),

            // Bottom Actions: Pill Buttons matching AppTheme (Cancel / Download)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Cancel / Close Pill Button
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(30.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 22.w,
                        vertical: 9.h,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppTheme.inactiveTabGradient,
                        borderRadius: BorderRadius.circular(30.r),
                        border: Border.all(color: Colors.white, width: 1.0),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 4,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        'Close',
                        style: GoogleFonts.nunitoSans(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 12.w),
                // Download Pill Button (Active Navy Gradient)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                      onDownload?.call();
                    },
                    borderRadius: BorderRadius.circular(30.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 22.w,
                        vertical: 9.h,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppTheme.activeTabGradient,
                        borderRadius: BorderRadius.circular(30.r),
                        border: Border.all(
                          color: const Color(0xFF22284F),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.download_rounded,
                            size: 15.r,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            'Download',
                            style: GoogleFonts.nunitoSans(
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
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
}

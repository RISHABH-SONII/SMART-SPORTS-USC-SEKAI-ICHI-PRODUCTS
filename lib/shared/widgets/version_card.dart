import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../core/theme/app_theme.dart';
import 'app_download_progress_bar.dart';

class VersionCard extends StatelessWidget {
  final String version;
  final String fromDate;
  final String? toDate;
  final String fileName;
  final String uploadedAt;
  final String fileSize;
  final VoidCallback? onPreview;
  final VoidCallback? onDownload;
  final bool isDownloading;
  final double downloadProgress;

  const VersionCard({
    super.key,
    required this.version,
    required this.fromDate,
    this.toDate,
    required this.fileName,
    required this.uploadedAt,
    required this.fileSize,
    this.onPreview,
    this.onDownload,
    this.isDownloading = false,
    this.downloadProgress = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final String displayToDate = (toDate == null || toDate!.trim().isEmpty)
        ? 'Not Applicable'
        : toDate!;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: 8.h, right: 7.w, bottom: 8.h, left: 7.w),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(5.r),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 4,
            offset: const Offset(0, 1),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            version,
            style: GoogleFonts.poppins(
              fontSize: 11.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
          ),
          SizedBox(height: 8.h),

          // Dates Row
          Row(
            children: [
              _buildDateSection('From Date', fromDate),
              SizedBox(width: 5.w),
              _buildDateSection('To Date', displayToDate),
            ],
          ),

          SizedBox(height: 10.h),
          Text(
            'Current File',
            style: GoogleFonts.nunitoSans(
              fontSize: 11.sp,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF333333),
            ),
          ),
          SizedBox(height: 6.h),

          // File details row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // PDF Icon Placeholder
              SvgPicture.asset(
                'assets/icons/pdf_icon.svg',
                width: 40.r,
                height: 40.r,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fileName,
                      style: GoogleFonts.nunitoSans(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF333333),
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'uploaded on: $uploadedAt',
                      style: GoogleFonts.nunitoSans(
                        fontSize: 11.sp,
                        color: const Color(0xFF333333),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'size: $fileSize',
                      style: GoogleFonts.nunitoSans(
                        fontSize: 9.sp,
                        color: const Color(0xFF333333),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: 10.h),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: onPreview,
                  child: _buildOutlineButton(
                    Icons.visibility_outlined,
                    'Preview',
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: isDownloading
                    ? AppDownloadProgressBar(
                        progress: downloadProgress,
                        height: 24.h,
                        borderRadius: 5.r,
                        borderColor: const Color(0xFF666666),
                        gradient: AppTheme.darkNavyGradient,
                      )
                    : GestureDetector(
                        onTap: onDownload,
                        child: _buildOutlineButton(
                          Icons.file_upload_outlined,
                          'Download',
                          isDownload: true,
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateSection(String label, String dateValue) {
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 9.sp,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF333333),
              height: 1.3,
            ),
          ),
          SizedBox(width: 5.w),
          Expanded(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(5.r),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Text(
                        dateValue,
                        style: GoogleFonts.workSans(
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF333333),
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 12.r,
                    color: Colors.black54,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutlineButton(
    IconData icon,
    String label, {
    bool isDownload = false,
  }) {
    return Container(
      height: 24.h,
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(5.r),
        border: Border.all(color: const Color(0xFF666666), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 14.r, color: Colors.black87),
          SizedBox(width: 5.w),
          Text(
            label,
            style: GoogleFonts.nunitoSans(
              fontSize: 9.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF000000),
            ),
          ),
        ],
      ),
    );
  }
}

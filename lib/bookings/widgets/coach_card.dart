import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';

enum CoachStatus { pending, accepted, rejected }

class CoachCardData {
  final int id;
  final String name;
  final CoachStatus status;
  final double rating;
  final int reviewsCount;
  final String genderPreference;
  final String specialisation;
  final String experience;
  final String certification;
  final String language;
  final String availability;
  final String distance;
  final String hourlyRate;
  final String? imageUrl;
  final String? email;
  final String? certificationUrl;

  CoachCardData({
    required this.id,
    required this.name,
    required this.status,
    required this.rating,
    required this.reviewsCount,
    required this.genderPreference,
    required this.specialisation,
    required this.experience,
    required this.certification,
    required this.language,
    required this.availability,
    required this.distance,
    required this.hourlyRate,
    this.imageUrl,
    this.email,
    this.certificationUrl,
  });
}

class CoachCard extends StatelessWidget {
  final CoachCardData coach;
  final UserRole role;
  final VoidCallback? onMoreOptions;
  final bool isSelected;
  final VoidCallback? onTap;
  final bool canShowRatings;
  final bool linkifyCertification;
  final VoidCallback? onCertificationTap;

  const CoachCard({
    super.key,
    required this.coach,
    required this.role,
    this.onMoreOptions,
    this.isSelected = false,
    this.onTap,
    this.canShowRatings = true,
    this.linkifyCertification = false,
    this.onCertificationTap,
  });

  static String formatCertificationName(String raw) {
    var value = raw.trim();
    if (value.contains('/')) {
      value = value.split('/').last.split('?').first.trim();
    }
    return value.replaceFirst(
      RegExp(
        r'\.(webp|png|jpe?g|gif|bmp|heic|heif|avif|tiff?|svg|pdf|docx?|xlsx?|txt)$',
        caseSensitive: false,
      ),
      '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final String specString =
        (coach.specialisation == 'N/A' || coach.specialisation.trim().isEmpty)
        ? 'Not specified'
        : coach.specialisation.trim();
    final String certString =
        (coach.certification == 'N/A' || coach.certification.trim().isEmpty)
        ? 'Not specified'
        : coach.certification.trim();
    final String genderString =
        (coach.genderPreference == 'N/A' || coach.genderPreference.trim().isEmpty)
        ? 'Not specified'
        : coach.genderPreference.trim();
    final String locationString =
        (coach.distance == 'N/A' || coach.distance.trim().isEmpty)
        ? 'Not specified'
        : coach.distance.trim();
    final String availabilityString =
        (coach.availability == 'N/A' || coach.availability.trim().isEmpty)
        ? 'Not specified'
        : coach.availability.trim();
    final String languageString =
        (coach.language == 'N/A' || coach.language.trim().isEmpty)
        ? 'Not specified'
        : coach.language.trim();

    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onTap != null)
            GestureDetector(
              onTap: onTap,
              child: Container(
                margin: EdgeInsets.only(right: 12.w, top: 4.h),
                width: 15.w,
                height: 15.w,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF1B263B)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(4.r),
                  border: Border.all(
                    color: const Color(0xFF1B263B),
                    width: 1.5,
                  ),
                ),
                child: isSelected
                    ? Icon(Icons.check, size: 12.sp, color: Colors.white)
                    : null,
              ),
            ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.r),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFF212A3E),
                      // borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
                    ),
                    child: Row(
                      children: [
                        _buildAvatar(coach.name, coach.imageUrl),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Text(
                            coach.name,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.sp,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Body (Grid)
                  Padding(
                    padding: EdgeInsets.all(12.w),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Column 1
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildInfoBlock('Gender Prefer', genderString),
                              SizedBox(height: 8.h),
                              _buildInfoBlock('Specialization', specString),
                              SizedBox(height: 8.h),
                              _buildInfoBlock('Coaching Experience', coach.experience),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        // Column 2
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              linkifyCertification && certString != 'Not specified'
                                  ? _buildCertificationLinkBlock(
                                      'Certification',
                                      formatCertificationName(certString),
                                      onTap: onCertificationTap,
                                    )
                                  : _buildInfoBlock('Certification', certString),
                              SizedBox(height: 8.h),
                              _buildInfoBlock('Language Spoken', languageString),
                              SizedBox(height: 8.h),
                              _buildAvailabilityBlock(availabilityString),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        // Column 3
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildRatingBlock(coach.rating, coach.reviewsCount, canShow: canShowRatings),
                              SizedBox(height: 8.h),
                              _buildInfoBlock('Distance', locationString),
                              SizedBox(height: 8.h),
                              _buildInfoBlock(
                                'Hourly/Session Rate',
                                (coach.hourlyRate.trim().isEmpty ||
                                        coach.hourlyRate.trim() == 'N/A' ||
                                        coach.hourlyRate.trim() == 'Not specified')
                                    ? 'N/A'
                                    : coach.hourlyRate.trim(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailabilityBlock(String rawAvailability) {
    if (rawAvailability == 'N/A' ||
        rawAvailability.trim().isEmpty ||
        rawAvailability == 'Not specified') {
      return _buildInfoBlock('Availability', 'Not specified');
    }

    final dayRegex = RegExp(
      r'([A-Za-z]+)\s*:?\s*(\d{1,2}:\d{2}(?::\d{2})?\s*-\s*\d{1,2}:\d{2}(?::\d{2})?)',
      caseSensitive: false,
    );

    final matches = dayRegex.allMatches(rawAvailability);
    if (matches.isEmpty) {
      return _buildInfoBlock('Availability', rawAvailability);
    }

    final entries = <({String day, String time})>[];
    for (final m in matches) {
      final day = m.group(1) ?? '';
      var time = m.group(2) ?? '';
      time = time.replaceAllMapped(
        RegExp(r'(\d{1,2}:\d{2}):\d{2}'),
        (tm) => tm[1]!,
      );
      final formattedDay = day.isNotEmpty
          ? '${day[0].toUpperCase()}${day.substring(1).toLowerCase()}'
          : day;
      entries.add((day: formattedDay, time: time));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Availability',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 10.sp,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 2.h),
        ...entries.map((item) {
          return Padding(
            padding: EdgeInsets.only(bottom: 2.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.day} :',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    fontSize: 9.sp,
                    color: Colors.grey.shade600,
                    height: 1.3,
                  ),
                ),
                Text(
                  item.time,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    fontSize: 9.sp,
                    color: Colors.grey.shade600,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildCertificationLinkBlock(
    String label,
    String value, {
    VoidCallback? onTap,
  }) {
    final displayValue = value.trim().isEmpty ? 'Not specified' : value.trim();
    if (displayValue == 'Not specified') {
      return _buildInfoBlock(label, displayValue);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 10.sp,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 2.h),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 2.h),
            child: Text(
              displayValue,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 9.sp,
                color: const Color(0xFF007BFF),
                decoration: TextDecoration.underline,
                decorationColor: const Color(0xFF007BFF),
                height: 1.3,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoBlock(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 10.sp,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w500,
            fontSize: 9.sp,
            color: Colors.grey.shade600,
            height: 1.3,
          ),
        ),
      ],
    );
  }

  Widget _buildRatingBlock(double rating, int reviews, {bool canShow = true}) {
    if (!canShow) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lock_outline, size: 11.sp, color: const Color(0xFF64748B)),
              SizedBox(width: 4.w),
              Flexible(
                child: Text(
                  'Ratings Locked',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 8.sp,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF64748B),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 2.h),
          Row(
            children: [
              Icon(Icons.lock_outline, size: 11.sp, color: const Color(0xFF64748B)),
              SizedBox(width: 4.w),
              Flexible(
                child:Text(
                  'Reviews Locked',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    fontSize: 8.sp,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            ],
          ),

        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                rating.toStringAsFixed(1),
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 10.sp,
                  color: Colors.black87,
                ),
              ),
              SizedBox(width: 4.w),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (index) {
                  if (rating >= index + 1) {
                    return Icon(Icons.star, color: const Color(0xFFFFD700), size: 11.sp);
                  } else if (rating > index) {
                    return Icon(Icons.star_half, color: const Color(0xFFFFD700), size: 11.sp);
                  } else {
                    return Icon(Icons.star_border, color: const Color(0xFFFFD700), size: 11.sp);
                  }
                }),
              ),
            ],
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          '$reviews Reviews',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w500,
            fontSize: 9.sp,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(String name, String? imageUrl) {
    final initials = name.split(' ').map((e) => e.isNotEmpty ? e[0] : '').take(2).join('').toUpperCase();
    final bool hasImage = imageUrl != null && imageUrl.trim().isNotEmpty;
    return Container(
      width: 26.w,
      height: 26.w,
      decoration: BoxDecoration(
        color: Colors.grey.shade400,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24, width: 2),
        image: hasImage
            ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
            : null,
      ),
      child: !hasImage
          ? Center(
              child: Text(
                initials,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 10.sp,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    String subValue,
    Color labelColor,
    Color valueColor,
  ) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 4.w),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: Colors.grey.shade200, width: 1),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 8.sp,
                color: labelColor,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 14.sp,
                color: valueColor,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 2.h),
            Text(
              subValue,
              style: GoogleFonts.poppins(
                fontSize: 8.sp,
                color: labelColor.withValues(alpha: 0.6),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
    Color labelColor,
    Color valueColor,
  ) {
    final bool isPlaceholder = value == 'Not specified' || value == 'None';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(6.r),
          decoration: BoxDecoration(
            color: labelColor.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(6.r),
          ),
          child: Icon(icon, size: 16.sp, color: labelColor),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 9.sp,
                  color: labelColor.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 11.sp,
                  color: isPlaceholder ? valueColor.withValues(alpha: 0.4) : valueColor,
                  fontWeight: isPlaceholder ? FontWeight.normal : FontWeight.w500,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMoreOptionsButton(VoidCallback? onTap, SidebarThemeData theme) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: 14.h),
        decoration: BoxDecoration(
          color: theme.tileBackground.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: theme.tileBackground.withValues(alpha: 0.15)),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.more_horiz,
                color: theme.tileBackground.withValues(alpha: 0.6),
                size: 20,
              ),
              SizedBox(width: 10.w),
              Text(
                'MORE OPTIONS',
                style: GoogleFonts.poppins(
                  color: theme.tileBackground.withValues(alpha: 0.7),
                  fontWeight: FontWeight.bold,
                  fontSize: 9.sp,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

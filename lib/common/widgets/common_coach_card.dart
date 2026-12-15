import 'package:flutter/material.dart';
import 'package:smart_sports/common/widgets/certificate_preview_dialog.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

class CommonCoachCard extends StatelessWidget {
  final String coachName;
  final String avatarUrl;
  final bool isBlocked;
  final VoidCallback? onBlockToggled;
  final bool isBlockEnabled;

  final String genderPrefer;
  final String specialization;
  final String experience;
  final String certification;
  final String language;
  final String availability;
  final VoidCallback? onAvailabilityTap;
  final bool linkifyCertification;
  final VoidCallback? onCertificationTap;

  final double rating;
  final int reviews;
  final bool canShowRating;
  final String distance;
  final String hourlyRate;
  final EdgeInsetsGeometry? margin;

  const CommonCoachCard({
    super.key,
    required this.coachName,
    required this.avatarUrl,
    required this.isBlocked,
    this.onBlockToggled,
    this.isBlockEnabled = true,
    required this.genderPrefer,
    required this.specialization,
    required this.experience,
    required this.certification,
    required this.language,
    required this.availability,
    this.onAvailabilityTap,
    this.linkifyCertification = false,
    this.onCertificationTap,
    required this.rating,
    required this.reviews,
    required this.canShowRating,
    required this.distance,
    required this.hourlyRate,
    this.margin,
  });

  Widget _buildInfoBlock(
    String label,
    String value, {
    VoidCallback? onTap,
    double? fontSize,
    double? letterSpacing,
  }) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 10,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: fontSize ?? 9,
            letterSpacing: letterSpacing,
            color: Colors.grey.shade700,
            height: 1.3,
          ),
        ),
      ],
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: content,
      );
    }
    return content;
  }

  Widget _buildCertificationLinkBlock(String label, String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed == '-' || trimmed == 'N/A') {
      return _buildInfoBlock(label, value);
    }

    final displayName = formatCertificationDisplayName(trimmed);
    final labelText = displayName.isEmpty ? value : displayName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 10,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 2),
        InkWell(
          onTap: onCertificationTap,
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              labelText,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 9,
                color: Color(0xFF007BFF),
                decoration: TextDecoration.underline,
                decorationColor: Color(0xFF007BFF),
                height: 1.3,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _formatAvailability(String text) {
    if (text.isEmpty || text == '-') return text;

    // 1. Break into separate lines if comma-separated before day names or period names
    final dayRegex = RegExp(
      r',\s*(?=(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday|Mon|Tue|Wed|Thu|Fri|Sat|Sun|Weekend|Weekends|Weekday|Weekdays|Daily|Everyday|Every\s+day|All\s+days|Holiday|Holidays|Public\s+Holiday|Public\s+Holidays)\b)',
      caseSensitive: false,
    );
    String formatted = text;
    if (dayRegex.hasMatch(formatted)) {
      formatted = formatted.replaceAll(dayRegex, '\n');
    }

    // 2. Format each line into 12-hour AM/PM format (e.g. "Monday: 7:00 AM - 8:00 PM")
    final lines = formatted.split('\n').map((line) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed == '-') return trimmed;

      // Capitalize first character of the day name (e.g. "tuesday" -> "Tuesday")
      String lineResult = trimmed;
      if (lineResult.isNotEmpty && RegExp(r'^[a-z]').hasMatch(lineResult)) {
        lineResult = lineResult[0].toUpperCase() + lineResult.substring(1);
      }

      if (lineResult.toUpperCase().contains('AM') || lineResult.toUpperCase().contains('PM')) {
        return lineResult;
      }

      final match = RegExp(
        r'^([A-Za-z]+)\s*[:\-]?\s*(\d{1,2}:\d{2}(?::\d{2})?)\s*[-–to\s]+\s*(\d{1,2}:\d{2}(?::\d{2})?)$',
        caseSensitive: false,
      ).firstMatch(lineResult);

      if (match != null) {
        final day = match.group(1)!;
        final start = _to12H(match.group(2)!);
        final end = _to12H(match.group(3)!);
        final capDay = day.isNotEmpty
            ? day[0].toUpperCase() + day.substring(1).toLowerCase()
            : day;
        return '$capDay: $start - $end';
      }

      return lineResult;
    }).toList();

    return lines.join('\n');
  }

  static String _to12H(String t) {
    final clean = t.trim();
    if (clean.isEmpty) return clean;
    if (clean.toUpperCase().contains('AM') || clean.toUpperCase().contains('PM')) {
      return clean;
    }
    final parts = clean.split(':');
    if (parts.isEmpty) return clean;
    final h = int.tryParse(parts[0]);
    if (h == null) return clean;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final period = (h >= 12 && h < 24) ? 'PM' : 'AM';
    final displayH = (h == 0 || h == 24) ? 12 : (h > 12 ? h - 12 : h);
    final mStr = m.toString().padLeft(2, '0');
    return '$displayH:$mStr $period';
  }

  Widget _buildRatingBlock() {
    if (!canShowRating) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.lock_outline, size: 12, color: Color(0xFF64748B)),
              SizedBox(width: 4),
              Text(
                'Ratings Locked',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: const [
              Icon(Icons.lock_outline, size: 12, color: Color(0xFF64748B)),
              SizedBox(width: 4),
               Text(
                'Reviews Locked',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                  fontStyle: FontStyle.italic,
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
        Row(
          children: [
            Text(
              rating.toStringAsFixed(1),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 10,
                color: Colors.black87,
              ),
            ),
            const SizedBox(width: 4),
            Row(
              children: List.generate(5, (index) {
                if (rating >= index + 1) {
                  return const Icon(
                    Icons.star,
                    color: Color(0xFFFFD700),
                    size: 12,
                  );
                } else if (rating > index) {
                  return const Icon(
                    Icons.star_half,
                    color: Color(0xFFFFD700),
                    size: 12,
                  );
                } else {
                  return const Icon(
                    Icons.star_border,
                    color: Color(0xFFFFD700),
                    size: 12,
                  );
                }
              }),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '$reviews Reviews',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 9,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    final initials = coachName
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join('')
        .toUpperCase();
    final bool hasImage =
        avatarUrl.isNotEmpty &&
        (avatarUrl.startsWith('http://') || avatarUrl.startsWith('https://'));
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.grey.shade400,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24, width: 2),
        image: hasImage
            ? DecorationImage(image: NetworkImage(avatarUrl), fit: BoxFit.cover)
            : null,
      ),
      child: !hasImage
          ? Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF83A4D4), Color(0xFFB6FBFF)],
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 8,
            spreadRadius: 0,
            offset: const Offset(0, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
              ),
            ),
            // Removed top radius as requested
            child: Row(
              children: [
                _buildAvatar(),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    coachName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onBlockToggled != null) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: isBlockEnabled ? onBlockToggled : null,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isBlocked ? AppTheme.success : AppTheme.error,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white,
                          width: 1.0,
                        ),
                      ),
                      child: Text(
                        isBlocked ? 'Unblock' : 'Block',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Body Grid
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Column 1
                Expanded(
                  flex: 7,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoBlock('Gender Prefer', genderPrefer),
                      const SizedBox(height: 12),
                      _buildInfoBlock('Specialization', specialization),
                      const SizedBox(height: 12),
                      _buildInfoBlock('Coaching Experience', experience),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // Column 2 (Allocated more space for availability)
                Expanded(
                  flex: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      linkifyCertification
                          ? _buildCertificationLinkBlock(
                              'Certification',
                              certification,
                            )
                          : _buildInfoBlock('Certification', certification),
                      const SizedBox(height: 12),
                      _buildInfoBlock('Language Spoken', language),
                      const SizedBox(height: 12),
                      _buildInfoBlock(
                        'Availability',
                        _formatAvailability(availability),
                        onTap: onAvailabilityTap,
                        fontSize: 9,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // Column 3
                Expanded(
                  flex: 7,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildRatingBlock(),
                      const SizedBox(height: 12),
                      _buildInfoBlock('Distance', distance),
                      const SizedBox(height: 12),
                      _buildInfoBlock('Hourly/Session Rate', hourlyRate),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

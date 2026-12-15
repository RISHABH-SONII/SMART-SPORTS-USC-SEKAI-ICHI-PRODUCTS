import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';

enum PlayerStatus { joining, notAvailable, pending }

class PlayerCardData {
  final int id;
  final String name;
  final PlayerStatus status;
  final int age;
  final String sport;
  final String position;
  final String team;
  final String level;
  final int matches;
  final int goals;
  final int assists;
  final String distance;
  final String venue;
  final String address;
  final String availability;
  final String attendance;
  final String medical;
  final String language;
  final String? imageUrl;

  PlayerCardData({
    required this.id,
    required this.name,
    required this.status,
    required this.age,
    required this.sport,
    required this.position,
    required this.team,
    required this.level,
    required this.matches,
    required this.goals,
    required this.assists,
    required this.distance,
    required this.venue,
    required this.address,
    required this.availability,
    required this.attendance,
    required this.medical,
    required this.language,
    this.imageUrl,
  });
}

class PlayerCard extends StatelessWidget {
  final PlayerCardData player;
  final UserRole role;
  final VoidCallback? onMoreOptions;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;
  final bool isSelected;
  final VoidCallback? onTap;

  const PlayerCard({
    super.key,
    required this.player,
    required this.role,
    this.onMoreOptions,
    this.onAccept,
    this.onReject,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
                    decoration: BoxDecoration(
                      color: const Color(0xFF212A3E), // Dark Navy Header
                      // borderRadius: BorderRadius.vertical(top: Radius.circular(16.r)),
                    ),
                    child: Row(
                      children: [
                        _buildAvatar(player.name, player.imageUrl),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Text(
                            player.name,
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13.sp,
                            ),
                          ),
                        ),
                        _buildHeaderAction(player.status),
                      ],
                    ),
                  ),

                  // Body (Grid)
                  Padding(
                    padding: EdgeInsets.all(10.w),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Column 1
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildInfoBlock('Age', '${player.age}'),
                              SizedBox(height: 6.h),
                              _buildInfoBlock(
                                'Primary Sport',
                                '${player.sport} - ${player.position}',
                              ),
                              SizedBox(height: 6.h),
                              _buildInfoBlock('Club Affiliation', player.team),
                              SizedBox(height: 6.h),
                              _buildInfoBlock('Skill Level', player.level),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        // Column 2
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildInfoBlock(
                                'Player Stats',
                                'Matches Played: ${player.matches},\nGoals: ${player.goals}, Assists: ${player.assists}',
                              ),
                              SizedBox(height: 6.h),
                              _buildInfoBlock(
                                'Location Distance',
                                '${player.distance}\n${player.address}',
                              ),
                              SizedBox(height: 6.h),
                              _buildInfoBlock(
                                'Availability',
                                player.availability,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        // Column 3
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildInfoBlock(
                                'Participation',
                                player.attendance,
                              ),
                              SizedBox(height: 6.h),
                              _buildInfoBlock('Medical Notes', player.medical),
                              SizedBox(height: 6.h),
                              _buildInfoBlock(
                                'Language Spoken',
                                player.language,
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

  Widget _buildAvatar(String name, String? imageUrl) {
    final initials = name
        .split(' ')
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join('')
        .toUpperCase();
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
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 10.sp,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildHeaderAction(PlayerStatus status) {
    if (status == PlayerStatus.joining) {
      return _buildPill('Joining', const Color(0xFF22C55E)); // Green
    } else if (status == PlayerStatus.notAvailable) {
      return _buildPill('Not Available', const Color(0xFFEF4444)); // Red
    } else {
      // Pending
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildPill('Reject', const Color(0xFFEF4444), onTap: onReject),
          SizedBox(width: 8.w),
          _buildPill('Accept', const Color(0xFF22C55E), onTap: onAccept),
        ],
      );
    }
  }

  Widget _buildPill(String text, Color bgColor, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.5.h),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Text(
          text,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 9.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoBlock(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 8.sp,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 7.5.sp,
            color: Colors.grey.shade600,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

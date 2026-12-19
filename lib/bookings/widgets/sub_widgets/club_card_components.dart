import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_strings.dart';
import '../selected_club_booking_card.dart';

const kBlue = Color(0xFF1A6FE8);
const kBlueSoft = Color(0xFFE8F0FD);
const kGreenText = Color(0xFF1A6B3C);
const kGreenBg = Color(0xFFD6F4E5);
const kAmberBg = Color(0xFFFFF4E0);
const kAmberText = Color(0xFF7A4F00);
const kBorderColor = Color(0xFFE4E8EF);
const kLabelColor = Color(0xFF9AA3B2);
const kSportBorder = Color(0xFFB8D4F8);
const kSportBg = Color(0xFFEBF3FF);
const kSportText = Color(0xFF1A5DC8);

class ClubCardHeader extends StatelessWidget {
  final SelectedClubCardData club;
  final bool isFav;
  final VoidCallback onFavToggle;
  final bool showFavourite;

  const ClubCardHeader({
    super.key,
    required this.club,
    required this.isFav,
    required this.onFavToggle,
    this.showFavourite = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  club.clubName,
                  style: GoogleFonts.poppins(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                    height: 1.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showFavourite) ...[
                SizedBox(width: 8.w),
                GestureDetector(
                  onTap: onFavToggle,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isFav ? Icons.bookmark : Icons.bookmark_border,
                        size: 15.sp,
                        color: kBlue,
                      ),
                      SizedBox(width: 3.w),
                      Text(
                        AppStrings.favourite,
                        style: GoogleFonts.poppins(
                          fontSize: 11.sp,
                          color: kBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                decoration: BoxDecoration(
                  border: Border.all(color: kBlue, width: 1.2),
                  borderRadius: BorderRadius.circular(30.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on_rounded, size: 12.sp, color: kBlue),
                    SizedBox(width: 4.w),
                    Text(
                      club.location,
                      style: GoogleFonts.poppins(
                        fontSize: 10.sp,
                        color: kBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ClubCardStatsRow extends StatelessWidget {
  final SelectedClubCardData club;
  final bool showStats;

  const ClubCardStatsRow({
    super.key,
    required this.club,
    this.showStats = true,
  });

  @override
  Widget build(BuildContext context) {
    final rating = club.rating ?? 0.0;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  rating.toStringAsFixed(1),
                  style: GoogleFonts.poppins(
                    fontSize: 26.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.black87,
                    height: 1.0,
                  ),
                ),
                SizedBox(height: 4.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    if (rating >= i + 1) {
                      return Icon(Icons.star_rounded, size: 11.sp, color: Colors.amber.shade500);
                    } else if (rating > i) {
                      return Icon(Icons.star_half_rounded, size: 11.sp, color: Colors.amber.shade500);
                    } else {
                      return Icon(Icons.star_outline_rounded, size: 11.sp, color: Colors.grey.shade300);
                    }
                  }),
                ),
                SizedBox(height: 3.h),
                Text(
                  AppStrings.clubRating,
                  style: GoogleFonts.poppins(
                    fontSize: 8.sp,
                    color: kLabelColor,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (showStats) ...[
            SizedBox(width: 8.w),
            Container(width: 1, height: 48.h, color: kBorderColor),
            SizedBox(width: 8.w),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(
                    child: _StatBox(label: AppStrings.branches, value: club.branches.toString()),
                  ),
                  SizedBox(width: 4.w),
                  Expanded(child: _StatBox(label: AppStrings.courts, value: club.courts.toString())),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;

  const _StatBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 7.5.sp,
            color: kLabelColor,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 5.h),
        Container(
          width: double.infinity,
          constraints: BoxConstraints(maxWidth: 42.w),
          padding: EdgeInsets.symmetric(vertical: 4.h),
          decoration: BoxDecoration(
            border: Border.all(color: kBorderColor, width: 1.2),
            borderRadius: BorderRadius.circular(8.r),
            color: const Color(0xFFF8FAFB),
          ),
          alignment: Alignment.center,
          child: Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}

class ClubCardSportsAndCoach extends StatelessWidget {
  final SelectedClubCardData club;

  const ClubCardSportsAndCoach({super.key, required this.club});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.availableSports,
                  style: GoogleFonts.poppins(
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w700,
                    color: kLabelColor,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 8.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: club.sportsNames.map<Widget>((sport) {
                    return Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: kSportBg,
                        border: Border.all(color: kSportBorder, width: 1),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        sport,
                        style: GoogleFonts.poppins(
                          fontSize: 10.sp,
                          color: kSportText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          SizedBox(width: 16.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                AppStrings.coach,
                style: GoogleFonts.poppins(
                  fontSize: 9.sp,
                  fontWeight: FontWeight.w700,
                  color: kLabelColor,
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: 8.h),
              SizedBox(
                height: 32.h,
                width: (18.w * (math.min(club.coaches ?? 1, 4) - 1) + 28.w),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: List.generate(
                    math.min(club.coaches ?? 1, 4),
                    (index) => Positioned(
                      left: index * 18.w,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 14.r,
                          backgroundColor: kBlueSoft,
                          backgroundImage: NetworkImage(
                            'https://i.pravatar.cc/100?img=${index + 10}',
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ClubCardActionButtons extends StatelessWidget {
  final VoidCallback? onShareTap;
  final VoidCallback? onCollaborateTap;
  final VoidCallback? onCoachTap;
  final VoidCallback? onPlayersTap;
  final VoidCallback? onReviewsTap;

  const ClubCardActionButtons({
    super.key,
    this.onShareTap,
    this.onCollaborateTap,
    this.onCoachTap,
    this.onPlayersTap,
    this.onReviewsTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryButtons = [
      (AppStrings.collaborate, Icons.group_add_outlined),
      (AppStrings.share, Icons.share_outlined),
    ];
    final secondaryButtons = [
      (AppStrings.coach, Icons.sports_outlined),
      (AppStrings.players, Icons.people_outline),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
      child: Column(
        children: [
          Row(
            children: primaryButtons.map((b) {
              VoidCallback? callback;
              if (b.$1 == AppStrings.share) {
                callback = onShareTap;
              } else if (b.$1 == AppStrings.collaborate) {
                callback = onCollaborateTap;
              }

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: b == primaryButtons.last ? 0 : 8.w),
                  child: ClubCardBtn(
                    label: b.$1,
                    icon: b.$2,
                    primary: true,
                    onPressed: callback,
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: 8.h),
          Row(
            children: secondaryButtons.map((b) {
              VoidCallback? callback;
              if (b.$1 == AppStrings.coach) {
                callback = onCoachTap;
              } else if (b.$1 == AppStrings.players) {
                callback = onPlayersTap;
              }

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: b == secondaryButtons.last ? 0 : 8.w),
                  child: ClubCardBtn(
                    label: b.$1,
                    icon: b.$2,
                    primary: false,
                    onPressed: callback,
                  ),
                ),
              );
            }).toList(),
          ),
          SizedBox(height: 8.h),
          ClubCardBtn(
            label: AppStrings.reviews,
            icon: Icons.star_outline,
            primary: false,
            fullWidth: true,
            onPressed: onReviewsTap,
          ),
        ],
      ),
    );
  }
}

class ClubCardBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool primary;
  final bool fullWidth;
  final VoidCallback? onPressed;

  const ClubCardBtn({
    super.key,
    required this.label,
    required this.icon,
    this.primary = true,
    this.fullWidth = false,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: fullWidth ? double.infinity : null,
      child: ElevatedButton.icon(
        onPressed: onPressed ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '$label${AppStrings.comingSoonSuffix}',
                    style: GoogleFonts.poppins(),
                  ),
                  backgroundColor: kBlue,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8.r)),
                ),
              );
            },
        icon: Icon(icon, size: 15.sp),
        label: Text(
          label,
          style: GoogleFonts.poppins(fontSize: 11.sp, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: primary ? kBlue : const Color(0xFFF0F4FF),
          foregroundColor: primary ? Colors.white : kBlue,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30.r)),
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        ),
      ),
    );
  }
}

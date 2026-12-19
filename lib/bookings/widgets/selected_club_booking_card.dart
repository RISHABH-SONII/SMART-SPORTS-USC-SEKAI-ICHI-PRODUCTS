import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_strings.dart';
import '../../shared/widgets/share_link_dialog.dart';
import 'sub_widgets/club_card_components.dart';
import '../../core/widgets/loading_widget.dart';

class SelectedClubCardData {
  final String clubName;
  final String location;
  final bool isFavorite;
  final double? rating;
  final int branches;
  final int courts;
  final String discount;
  final List<String> sportsNames;
  final int? coaches;
  final int? branchId;
  final String? imageUrl;
  final String? shareUrl;

  const SelectedClubCardData({
    required this.clubName,
    required this.location,
    required this.isFavorite,
    this.rating,
    required this.branches,
    required this.courts,
    required this.discount,
    required this.sportsNames,
    this.coaches,
    this.branchId,
    this.imageUrl,
    this.shareUrl,
  });
}

class SelectedClubCard extends ConsumerStatefulWidget {
  final SelectedClubCardData club;
  final VoidCallback? onTap;
  final String? title;
  final bool isSelected;

  const SelectedClubCard({
    super.key,
    required this.club,
    this.onTap,
    this.title,
    this.isSelected = false,
  });

  @override
  ConsumerState<SelectedClubCard> createState() => _SelectedClubCardState();
}

class _SelectedClubCardState extends ConsumerState<SelectedClubCard> {
  late bool _isFav;

  @override
  void initState() {
    super.initState();
    _isFav = widget.club.isFavorite;

    if (widget.club.branchId != null) {
      Future.microtask(() {
        if (mounted) {
          bool initialFav = widget.club.isFavorite;
          final clubsAsync = ref.read(clubsProvider);
          if (clubsAsync.hasValue && clubsAsync.value != null) {
            for (var c in clubsAsync.value!) {
              if (c.id == widget.club.branchId) {
                initialFav = c.isFavorite;
                break;
              }
            }
          }
          ref
              .read(clubFavouriteProvider(widget.club.branchId!).notifier)
              .setInitialValue(initialFav);
        }
      });
    }
  }

  Widget _buildClubImage(String? url) {
    final bool isNetwork =
        url != null &&
        (url.startsWith('http://') || url.startsWith('https://'));
    Widget imageWidget;
    if (isNetwork) {
      imageWidget = Image.network(
        url,
        height: 150.h,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Image.asset(
          'assets/images/club_dummy.jpg',
          height: 150.h,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    } else {
      imageWidget = Image.asset(
        (url != null && url.isNotEmpty) ? url : 'assets/images/club_dummy.jpg',
        height: 150.h,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Image.asset(
          'assets/images/club_dummy.jpg',
          height: 150.h,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.only(topRight: Radius.circular(30.r)),
      child: Stack(
        children: [
          imageWidget,
          if (widget.isSelected)
            Positioned(
              top: 12.h,
              right: 12.w,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_circle, color: kBlue, size: 26.sp),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final club = widget.club;
    final branchId = club.branchId;
    final isFav = branchId != null
        ? (ref.watch(clubFavouriteProvider(branchId)).value ?? _isFav)
        : _isFav;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -38.h,
          left: 0.w,
          child: _buildDiscountPill(club.discount),
        ),
        GestureDetector(
          onTap: widget.onTap,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30.r),
                bottomRight: Radius.circular(30.r),
                topRight: Radius.circular(30.r),
              ),
              border: Border.all(
                color: widget.isSelected ? kBlue : Colors.grey.shade300,
                width: widget.isSelected ? 2.0 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: widget.isSelected
                      ? kBlue.withValues(alpha: 0.2)
                      : Colors.black.withValues(alpha: 0.5),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildClubImage(club.imageUrl),
                ClubCardHeader(
                  club: club,
                  isFav: isFav,
                  onFavToggle: () async {
                    if (branchId != null) {
                      AppLoader.show(context);
                      try {
                        final messenger = ScaffoldMessenger.of(context);
                        final response = await ref
                            .read(clubFavouriteProvider(branchId).notifier)
                            .toggleFavouriteWithClubId();
                        if (!mounted || response == null) return;
                        messenger
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                response.isFavorite == 1
                                    ? 'Favourite added successfully'
                                    : 'Favourite removed successfully',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                      } finally {
                        if (mounted) {
                          AppLoader.hide(context);
                        }
                      }
                    } else {
                      setState(() {
                        _isFav = !_isFav;
                      });
                    }
                  },
                ),
                _buildDivider(),
                ClubCardStatsRow(club: club),
                _buildDivider(),
                ClubCardSportsAndCoach(club: club),
                _buildDivider(),
                ClubCardActionButtons(
                  onShareTap: () {
                    final rawUrl = club.shareUrl;
                    final shareLink =
                        (rawUrl != null && rawUrl.trim().isNotEmpty)
                        ? rawUrl.trim()
                        : AppConfig.getClubShareUrl(club.branchId ?? 0);
                    ShareLinkDialog.show(
                      context,
                      shareUrl: shareLink,
                      title: 'Share Link',
                      typeLabel: 'Club',
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDiscountPill(String discountVal) {
    final String discountText = discountVal.isNotEmpty
        ? discountVal
        : '10% Off';

    return Container(
      padding: EdgeInsets.only(left: 8.w, right: 8.w, top: 8.h, bottom: 4.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20.0.r),
          topRight: Radius.circular(20.0.r),
        ),
        border: Border.all(color: Colors.grey.shade200, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(3, 0),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: const Color(0xFFFF5C00),
              borderRadius: BorderRadius.circular(30.r),
            ),
            child: Text(
              AppStrings.available,
              style: GoogleFonts.poppins(
                fontSize: 10.sp,
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Text(
            discountText,
            style: GoogleFonts.poppins(
              fontSize: 13.sp,
              fontWeight: FontWeight.w800,
              color: Colors.black87,
            ),
          ),
          SizedBox(width: 6.w),
          Text(
            AppStrings.specialDiscount.toUpperCase(),
            style: GoogleFonts.poppins(
              fontSize: 7.5.sp,
              fontWeight: FontWeight.w700,
              color: Colors.black54,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() =>
      const Divider(height: 1, thickness: 1, color: kBorderColor);
}

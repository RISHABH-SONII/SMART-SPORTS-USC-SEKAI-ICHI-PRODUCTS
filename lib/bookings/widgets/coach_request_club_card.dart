import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';

import '../../core/utils/app_date_utils.dart';
import '../models/booking_model.dart';
import 'player_avatar_row.dart';
import 'selected_club_booking_card.dart';

class CoachRequestClubCard extends ConsumerStatefulWidget {
  final SelectedClubCardData club;
  final BookingModel? booking;
  final VoidCallback? onTap;
  final String? title;
  final bool isSelected;
  final String? bookingAs;
  final String? sportType;
  final BookingRequestStatus? bookingStatus;
  final VoidCallback? onPay;
  final VoidCallback? onCancelBooking;
  final VoidCallback? onPlayRequest;
  final VoidCallback? onAcceptCollaboration;
  final VoidCallback? onRejectCollaboration;
  final VoidCallback? onCheckIn;

  const CoachRequestClubCard({
    super.key,
    required this.club,
    this.booking,
    this.onTap,
    this.title,
    this.isSelected = false,
    this.bookingAs,
    this.sportType,
    this.bookingStatus,
    this.onPay,
    this.onCancelBooking,
    this.onPlayRequest,
    this.onAcceptCollaboration,
    this.onRejectCollaboration,
    this.onCheckIn,
  });

  @override
  ConsumerState<CoachRequestClubCard> createState() =>
      _CoachRequestClubCardState();
}

class _CoachRequestClubCardState extends ConsumerState<CoachRequestClubCard> {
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

  // ─── Helpers ─────────────────────────────────────────────────────────────

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1).toLowerCase();
  }

  String _resolveBookingType() {
    final explicitType = widget.booking?.bookingType;
    if (explicitType != null && explicitType.trim().isNotEmpty) {
      final raw = explicitType.trim().toLowerCase();
      switch (raw) {
        case 'full_slot':
        case 'full slot':
        case 'full_day':
          return 'Full Slot';
        case 'individual_slot':
        case 'individual slot':
        case 'single_slot':
        case 'single slot':
          return 'Individual Slot';
        case 'everyday':
        case 'every_day':
          return 'Everyday';
        case 'everyweek':
        case 'every_week':
          return 'Everyweek';
        case 'everymonth':
        case 'every_month':
          return 'Everymonth';
        default:
          return raw
              .split('_')
              .map(
                (w) => w.isNotEmpty
                    ? '${w[0].toUpperCase()}${w.substring(1)}'
                    : '',
              )
              .join(' ');
      }
    }
    return '';
  }

  DateTime? _parseSlotDate(String slotDateStr) {
    final clean = slotDateStr.trim();
    if (clean.isEmpty) return null;
    final direct = DateTime.tryParse(clean);
    if (direct != null) return direct;
    if (clean.contains('-')) {
      final parts = clean.split('-');
      if (parts.length == 3) {
        if (parts[0].length == 4) return DateTime.tryParse(clean);
        if (parts[2].length == 4) {
          final year = int.tryParse(parts[2]);
          final p0 = int.tryParse(parts[0]);
          final p1 = int.tryParse(parts[1]);
          if (year != null && p0 != null && p1 != null) {
            return p0 > 12 ? DateTime(year, p1, p0) : DateTime(year, p0, p1);
          }
        }
      }
    }
    return null;
  }

  // ─── Top badge ───────────────────────────────────────────────────────────

  ({String text, Color bg, Color fg}) _resolveBadge() {
    final status = widget.booking?.requestStatus ?? widget.bookingStatus;
    if (status == null)
      return (text: 'Pending', bg: Colors.orange, fg: Colors.white);
    switch (status) {
      case BookingRequestStatus.waiting:
        return (text: 'Waiting', bg: Colors.orange, fg: Colors.white);
      case BookingRequestStatus.pending:
        return (text: 'Pending', bg: Colors.orange, fg: Colors.white);
      case BookingRequestStatus.requested:
        return (text: 'Requested', bg: Colors.orange, fg: Colors.white);
      case BookingRequestStatus.requestToPlay:
        return (text: 'Request to Play', bg: Colors.orange, fg: Colors.white);
      case BookingRequestStatus.joining:
        return (text: 'Joining', bg: Colors.blue, fg: Colors.white);
      case BookingRequestStatus.waitListConfirmed:
        return (
          text: 'Wait List Confirmed',
          bg: const Color(0xFFFFE600),
          fg: const Color(0xFF27354F),
        );
      case BookingRequestStatus.rejected:
        return (text: 'Rejected', bg: Colors.red, fg: Colors.white);
      case BookingRequestStatus.accepted:
        return (
          text: 'Accepted',
          bg: const Color(0xFF27AE60),
          fg: Colors.white,
        );
      case BookingRequestStatus.confirmed:
        return (text: 'Confirmed', bg: Colors.green, fg: Colors.white);
    }
  }

  // ─── Build helpers ────────────────────────────────────────────────────────

  Widget _pill({
    required String label,
    required Color bg,
    required Color fg,
    VoidCallback? onTap,
  }) {
    final container = Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          color: fg,
          fontSize: 7.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: container);
    }
    return container;
  }

  Widget _buildBadgeColumn(
    String title,
    String value, {
    bool isOutline = false,
    Color? color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 6.sp,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: 2.h),
        Container(
          width: double.infinity,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
          decoration: BoxDecoration(
            color: isOutline ? Colors.transparent : color,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: isOutline ? const Color(0xFF37474F) : Colors.transparent,
              width: 1,
            ),
          ),
          child: Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 7.sp,
              fontWeight: FontWeight.w600,
              color: isOutline ? const Color(0xFF37474F) : Colors.white,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildBookingTypePill(String bookingType) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.5.h),
      decoration: BoxDecoration(
        color: const Color(0xFF27354F),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Text(
        bookingType,
        style: GoogleFonts.poppins(
          fontSize: 7.sp,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildMockAvatars() {
    return SizedBox(
      width: 44.w,
      height: 20.h,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            child: CircleAvatar(
              radius: 10.r,
              backgroundImage: const NetworkImage(
                'https://i.pravatar.cc/150?img=1',
              ),
            ),
          ),
          Positioned(
            left: 12.w,
            child: CircleAvatar(
              radius: 10.r,
              backgroundImage: const NetworkImage(
                'https://i.pravatar.cc/150?img=2',
              ),
            ),
          ),
          Positioned(
            left: 24.w,
            child: CircleAvatar(
              radius: 10.r,
              backgroundImage: const NetworkImage(
                'https://i.pravatar.cc/150?img=3',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Left column ──────────────────────────────────────────────────────────

  Widget _buildLeftColumn(String bookingId) {
    final club = widget.club;
    final String actualUrl =
        (club.imageUrl != null && club.imageUrl!.isNotEmpty)
        ? club.imageUrl!
        : 'assets/images/club_dummy.jpg';
    final bool isNetwork = actualUrl.startsWith('http');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Club image + bookmark
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: isNetwork
                      ? Image.network(
                          actualUrl,
                          height: 72.h,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Image.asset(
                            'assets/images/club_dummy.jpg',
                            height: 72.h,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        )
                      : Image.asset(
                          actualUrl,
                          height: 72.h,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                ),
                Positioned(
                  top: 6.h,
                  right: 6.w,
                  child: GestureDetector(
                    onTap: _onFavToggle,
                    child: Icon(
                      _isFav ? Icons.bookmark : Icons.bookmark_border,
                      color: Colors.white,
                      size: 18.r,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 5.h),
            // Booking ID box
            Container(
              padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 4.w),
              decoration: BoxDecoration(
                color: const Color(0xFF27354f),
                borderRadius: BorderRadius.circular(6.r),
              ),
              alignment: Alignment.center,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Booking ID ',
                      style: GoogleFonts.poppins(
                        fontSize: 7.5.sp,
                        fontWeight: FontWeight.w500,
                        color: Colors.white70,
                      ),
                    ),
                    TextSpan(
                      text: bookingId,
                      style: GoogleFonts.poppins(
                        fontSize: 7.5.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        // Game Equipments section
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 6.h),
            Container(
              padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 4.w),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF83A4D4), Color(0xFFB6FBFF)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(6.r),
              ),
              alignment: Alignment.center,
              child: Text(
                'Game Equipments',
                style: GoogleFonts.poppins(
                  color: Colors.black87,
                  fontSize: 8.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(height: 6.h),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showComingSoon('Purchase'),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 6.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFF27354f),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Purchase',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 7.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 4.w),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _showComingSoon('Repair'),
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: 6.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFF27354f),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Repair',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 7.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  // ─── Right column ─────────────────────────────────────────────────────────

  Widget _buildRightColumn() {
    final club = widget.club;
    final booking = widget.booking;

    // Location
    String locationText = club.location;
    if (booking != null) {
      locationText =
          '${booking.club.address.city ?? ''}, ${booking.club.address.state ?? ''}';
    }

    // Reserved By
    final String reservedBy = booking?.reservedBy.name ?? 'Unknown';

    // Sport
    final String sportType = _capitalize(
      booking?.sportType.name ?? widget.sportType ?? 'Basketball',
    );

    // Booking As
    String bookingAs = _capitalize(
      booking?.bookingAs ?? widget.bookingAs ?? 'Owner',
    );

    // Distance
    String distance = 'N/A';
    if (booking?.distance != null) {
      String rawDist = booking!.distance!.trim();
      final fromVenueIdx = rawDist.toLowerCase().indexOf('from venue');
      if (fromVenueIdx != -1)
        rawDist = rawDist.substring(0, fromVenueIdx).trim();
      final fromIdx = rawDist.toLowerCase().indexOf('from');
      if (fromIdx != -1) rawDist = rawDist.substring(0, fromIdx).trim();
      if (rawDist.toLowerCase().contains('miles') ||
          rawDist.toLowerCase().contains('km') ||
          rawDist.toLowerCase().contains('mi')) {
        distance = rawDist;
      } else {
        final parsedDist = double.tryParse(rawDist);
        if (parsedDist != null) {
          distance = parsedDist == parsedDist.toInt()
              ? '${parsedDist.toInt()} Miles'
              : '${parsedDist.toStringAsFixed(1)} Miles';
        } else {
          distance = rawDist;
        }
      }
    }

    // Rating
    final String ratingStr =
        booking?.club.rating.toStringAsFixed(1) ??
        club.rating?.toStringAsFixed(1) ??
        '4.8';

    // Coach
    final String coachName = booking?.coaches.isNotEmpty == true
        ? booking!.coaches.first.name
        : 'N/A';
    final String coachEmail =
        booking?.coaches.isNotEmpty == true &&
            (booking!.coaches.first.email?.trim().isNotEmpty ?? false)
        ? booking!.coaches.first.email!.trim()
        : 'N/A';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Location & Players
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    locationText,
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  flex: 5,
                  child: Row(
                    children: [
                      Text(
                        'Players',
                        style: GoogleFonts.poppins(
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      SizedBox(width: 4.w),
                      if (booking != null && booking.players.isNotEmpty)
                        PlayerAvatarRow(
                          players: booking.players,
                          maxVisible: 3,
                          avatarSize: 16.r,
                        )
                      else
                        _buildMockAvatars(),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 2.h),
            // Reserved By & Coach
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reserved By',
                        style: GoogleFonts.poppins(
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),
                      Text(
                        reservedBy,
                        style: GoogleFonts.poppins(
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Coach',
                        style: GoogleFonts.poppins(
                          fontSize: 9.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          if (booking?.coaches.isNotEmpty == true) ...[
                            CircleAvatar(
                              radius: 10.r,
                              backgroundColor: Colors.grey.shade200,
                              backgroundImage:
                                  (booking!
                                          .coaches
                                          .first
                                          .imageUrl
                                          ?.isNotEmpty ??
                                      false)
                                  ? NetworkImage(
                                      booking.coaches.first.imageUrl!,
                                    )
                                  : null,
                              child:
                                  (booking.coaches.first.imageUrl?.isNotEmpty ??
                                      false)
                                  ? null
                                  : Icon(
                                      Icons.person,
                                      size: 12.r,
                                      color: Colors.grey.shade600,
                                    ),
                            ),
                            SizedBox(width: 4.w),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  coachName,
                                  style: GoogleFonts.poppins(
                                    fontSize: 9.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.lightBlue,
                                    height: 1,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (booking?.coaches.isNotEmpty == true &&
                                    coachEmail != 'N/A')
                                  Text(
                                    coachEmail,
                                    style: GoogleFonts.poppins(
                                      fontSize: 7.sp,
                                      color: Colors.grey.shade700,
                                      height: 1.2,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            _buildBookingSchedule(booking),
          ],
        ),
        // Bottom badge row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildBadgeColumn(
                'Booking As',
                bookingAs,
                isOutline: true,
              ),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: _buildBadgeColumn(
                'Sports Type',
                sportType,
                isOutline: true,
              ),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: _buildBadgeColumn('Distance', distance, isOutline: true),
            ),
            SizedBox(width: 8.w),
            // Rating
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 4.h),
                Text(
                  ratingStr,
                  style: GoogleFonts.poppins(
                    fontSize: 8.sp,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 2.h),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (index) {
                    final double rating = double.tryParse(ratingStr) ?? 0.0;
                    IconData iconData;
                    if (rating >= index + 1) {
                      iconData = Icons.star;
                    } else if (rating >= index + 0.5) {
                      iconData = Icons.star_half;
                    } else {
                      iconData = Icons.star_border;
                    }
                    return Icon(iconData, size: 8.sp, color: Colors.amber);
                  }),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  // ─── Booking Schedule (same logic as BookedClubCard) ──────────────────────

  Widget _buildBookingSchedule(BookingModel? booking) {
    final bookingType = _resolveBookingType();
    if (booking == null || booking.bookingSchedule.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 5.w,
            children: [
              Text(
                'Booking Schedule',
                style: GoogleFonts.poppins(
                  fontSize: 9.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),
              if (bookingType.isNotEmpty) _buildBookingTypePill(bookingType),
            ],
          ),
          Text(
            'N/A',
            style: GoogleFonts.poppins(
              fontSize: 8.5.sp,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      );
    }

    String formatHHMM(String hhmm) => hhmm.length == 4
        ? '${hhmm.substring(0, 2)}:${hhmm.substring(2)}'
        : hhmm;

    String formatTimeRange(List<String> slots) {
      if (slots.isEmpty) return '';
      try {
        final sortedSlots = List<String>.from(slots)..sort();
        final List<String> ranges = [];
        String? currentStart;
        String? currentEnd;
        for (final s in sortedSlots) {
          final parts = s.split('_');
          if (parts.length != 2) throw Exception();
          final start = parts[0];
          final end = parts[1];
          if (currentStart == null) {
            currentStart = start;
            currentEnd = end;
          } else if (currentEnd == start) {
            currentEnd = end;
          } else {
            ranges.add(
              '${formatHHMM(currentStart)}-${formatHHMM(currentEnd!)}',
            );
            currentStart = start;
            currentEnd = end;
          }
        }
        if (currentStart != null && currentEnd != null) {
          ranges.add('${formatHHMM(currentStart)}-${formatHHMM(currentEnd)}');
        }
        return ' (${ranges.join(', ')})';
      } catch (_) {
        return ' (${slots.join(', ')})';
      }
    }

    final Map<String, _CoachScheduleGroup> groups = {};

    for (final sched in booking.bookingSchedule) {
      final slotDateTime = _parseSlotDate(sched.slotDate);
      final formattedDate = slotDateTime != null
          ? AppDateUtils.formatGlobalDate(ref, slotDateTime)
          : sched.slotDate;

      String courtLabel =
          (sched.courtNo != null && sched.courtNo!.trim().isNotEmpty)
          ? sched.courtNo!.trim()
          : sched.courtId.toString();
      if (!courtLabel.toLowerCase().startsWith('court')) {
        courtLabel = 'Court $courtLabel';
      }

      final key = '$courtLabel::$formattedDate';
      final group = groups.putIfAbsent(
        key,
        () => _CoachScheduleGroup(
          courtLabel: courtLabel,
          formattedDate: formattedDate,
        ),
      );

      final bCount =
          (sched.booked.count > 0
                  ? sched.booked.count
                  : sched.booked.slots.length)
              .toInt();
      final wCount =
          (sched.waiting.count > 0
                  ? sched.waiting.count
                  : sched.waiting.slots.length)
              .toInt();

      group.bookedCount += bCount;
      for (final s in sched.booked.slots) {
        if (!group.bookedSlots.contains(s)) group.bookedSlots.add(s);
      }
      group.waitingCount += wCount;
      for (final s in sched.waiting.slots) {
        if (!group.waitingSlots.contains(s)) group.waitingSlots.add(s);
      }
    }

    final List<InlineSpan> allSpans = [];
    for (int i = 0; i < groups.length; i++) {
      final group = groups.values.elementAt(i);
      if (i > 0) {
        allSpans.add(
          TextSpan(
            text: '   |   ',
            style: GoogleFonts.poppins(
              fontSize: 8.5.sp,
              fontWeight: FontWeight.w400,
              color: Colors.grey.shade400,
            ),
          ),
        );
      }
      allSpans.add(
        TextSpan(
          text: '${group.courtLabel} • ${group.formattedDate}',
          style: GoogleFonts.poppins(
            fontSize: 8.5.sp,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade700,
          ),
        ),
      );
      if (group.bookedCount > 0) {
        allSpans.add(
          TextSpan(
            text: ' • ',
            style: GoogleFonts.poppins(
              fontSize: 8.5.sp,
              color: Colors.grey.shade500,
            ),
          ),
        );
        allSpans.add(
          TextSpan(
            text:
                '${group.bookedCount} Booked${formatTimeRange(group.bookedSlots)}',
            style: GoogleFonts.poppins(
              fontSize: 8.5.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF2E7D32),
            ),
          ),
        );
      }
      if (group.waitingCount > 0) {
        allSpans.add(
          TextSpan(
            text: ' • ',
            style: GoogleFonts.poppins(
              fontSize: 8.5.sp,
              color: Colors.grey.shade500,
            ),
          ),
        );
        allSpans.add(
          TextSpan(
            text:
                '${group.waitingCount} Waiting${formatTimeRange(group.waitingSlots)}',
            style: GoogleFonts.poppins(
              fontSize: 8.5.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFE65100),
            ),
          ),
        );
      }
      if (group.bookedCount == 0 && group.waitingCount == 0) {
        allSpans.add(
          TextSpan(
            text: ' • No slots',
            style: GoogleFonts.poppins(
              fontSize: 8.5.sp,
              color: Colors.grey.shade500,
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 5.w,
          children: [
            Text(
              'Booking Schedule',
              style: GoogleFonts.poppins(
                fontSize: 9.sp,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            if (bookingType.isNotEmpty) _buildBookingTypePill(bookingType),
          ],
        ),
        SizedBox(height: 1.h),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Text.rich(
            TextSpan(children: allSpans),
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ],
    );
  }

  // ─── Action callbacks ─────────────────────────────────────────────────────

  Future<void> _onFavToggle() async {
    final branchId = widget.club.branchId;
    if (branchId != null) {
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
    } else {
      setState(() {
        _isFav = !_isFav;
      });
    }
  }

  void _showComingSoon(String action) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$action Coming Soon'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ─── Top bar action buttons ───────────────────────────────────────────────

  Widget _buildTopBarActions() {
    final booking = widget.booking;
    final status = booking?.requestStatus ?? widget.bookingStatus;

    if (status == BookingRequestStatus.accepted) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.onCancelBooking != null)
            GestureDetector(
              onTap: widget.onCancelBooking,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                margin: EdgeInsets.only(right: 6.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFE74C3C),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  'Cancel\nCoaching',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 7.sp,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                  ),
                ),
              ),
            ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: const Color(0xFF27AE60),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              'Accepted',
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 7.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Cancel button — for cancelable statuses
        if (widget.onCancelBooking != null &&
            status != BookingRequestStatus.confirmed &&
            status != BookingRequestStatus.waitListConfirmed &&
            status != BookingRequestStatus.rejected)
          GestureDetector(
            onTap: widget.onCancelBooking,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
              margin: EdgeInsets.only(right: 6.w),
              decoration: BoxDecoration(
                color: const Color(0xFFE74C3C),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 7.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

        // Accept / Reject for "requested" collaboration
        if (status == BookingRequestStatus.requested) ...[
          GestureDetector(
            onTap: widget.onRejectCollaboration,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
              margin: EdgeInsets.only(right: 4.w),
              decoration: BoxDecoration(
                color: const Color(0xFFE74C3C),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                'Reject',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 7.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: widget.onAcceptCollaboration,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
              decoration: BoxDecoration(
                color: const Color(0xFF27AE60),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                'Accept',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 7.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ] else ...[
          // Status badge (tappable for requestToPlay)
          GestureDetector(
            onTap: status == BookingRequestStatus.requestToPlay
                ? widget.onPlayRequest
                : null,
            child: () {
              final badge = _resolveBadge();
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: badge.bg,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  badge.text,
                  style: GoogleFonts.poppins(
                    color: badge.fg,
                    fontSize: 7.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }(),
          ),
          // Pay button for waitListConfirmed
          if (status == BookingRequestStatus.waitListConfirmed &&
              widget.onPay != null) ...[
            SizedBox(width: 6.w),
            GestureDetector(
              onTap: widget.onPay,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: const Color(0xFF2ECC71),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  'Pay',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 7.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
          // Attendance / Check In status for confirmed, accepted, or check-in eligible bookings
          if (status != BookingRequestStatus.rejected &&
              (status == BookingRequestStatus.confirmed ||
                  status == BookingRequestStatus.accepted ||
                  booking?.canCheckIn == true ||
                  booking?.attendanceStatus
                          ?.toLowerCase()
                          .replaceAll('-', '_')
                          .trim() ==
                      'checked_in' ||
                  booking?.attendanceStatus
                          ?.toLowerCase()
                          .replaceAll('-', '_')
                          .trim() ==
                      'no_show')) ...[
            () {
              final att = booking?.attendanceStatus
                  ?.toLowerCase()
                  .replaceAll('-', '_')
                  .trim();
              if (att == 'checked_in') {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 4.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2ECC71),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        'Checked In',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 7.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                );
              } else if (att == 'no_show') {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 4.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFBDC3C7),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        'No Show',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 7.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                );
              } else if (booking?.canCheckIn == true) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 4.w),
                    GestureDetector(
                      onTap: widget.onCheckIn,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF007BFF),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          'Check In',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 7.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              return const SizedBox.shrink();
            }(),
          ],
        ],
      ],
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final club = widget.club;
    final booking = widget.booking;

    final String rawClubName = booking?.club.name ?? club.clubName;
    final clubName = rawClubName
        .split(' ')
        .map(
          (w) => w.isNotEmpty
              ? '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}'
              : w,
        )
        .join(' ');
    final bookingId = booking?.bookingId.toString() ?? 'N/A';

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(16.r),
            bottomRight: Radius.circular(16.r),
          ),
          border: Border.all(
            color: widget.isSelected ? Colors.blue : Colors.grey.shade300,
            width: widget.isSelected ? 2.0 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Dark Top Bar ──────────────────────────────────────────────
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
              decoration: const BoxDecoration(color: Color(0xFF27354f)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      clubName,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 9.sp,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  _buildTopBarActions(),
                ],
              ),
            ),

            // ── Body ──────────────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.all(8.r),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 30, child: _buildLeftColumn(bookingId)),
                    SizedBox(width: 8.w),
                    Expanded(flex: 70, child: _buildRightColumn()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Schedule group helper ─────────────────────────────────────────────────

class _CoachScheduleGroup {
  final String courtLabel;
  final String formattedDate;
  int bookedCount = 0;
  final List<String> bookedSlots = [];
  int waitingCount = 0;
  final List<String> waitingSlots = [];

  _CoachScheduleGroup({required this.courtLabel, required this.formattedDate});
}

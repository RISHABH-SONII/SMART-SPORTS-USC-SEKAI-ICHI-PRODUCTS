import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/bookings/models/booking_model.dart';
import 'package:smart_sports/bookings/widgets/player_avatar_row.dart';
import 'package:smart_sports/bookings/widgets/selected_club_booking_card.dart';

class ArchivedClubCard extends StatelessWidget {
  final SelectedClubCardData club;
  final BookingModel? booking;
  final String? bookingType;
  final VoidCallback? onTap;

  const ArchivedClubCard({
    Key? key,
    required this.club,
    this.booking,
    this.bookingType,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final clubName = booking?.club.name ?? club.clubName;
    final bookingId = booking?.bookingId.toString() ?? 'N/A';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(16.r),
            bottomRight: Radius.circular(16.r),
          ),
          border: Border.all(color: Colors.grey.shade300, width: 1),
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
            // Top Bar
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
              decoration: const BoxDecoration(color: Color(0xFF27354f)),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      clubName,
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                    decoration: BoxDecoration(
                      color: const Color(0xFFBDC3C7),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      'Archived',
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 9.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Body
            Padding(
              padding: EdgeInsets.all(8.r),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Left Column
                    Expanded(flex: 30, child: _buildLeftColumn(bookingId)),
                    SizedBox(width: 8.w),
                    // Right Column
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

  String? _resolveBookingType() {
    final explicitType = bookingType ?? booking?.bookingType;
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
              .map((w) => w.isNotEmpty
                  ? '${w[0].toUpperCase()}${w.substring(1)}'
                  : '')
              .join(' ');
      }
    }

    return null;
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

  Widget _buildLeftColumn(String bookingId) {
    final String actualUrl = (club.imageUrl != null && club.imageUrl!.isNotEmpty)
        ? club.imageUrl!
        : 'assets/images/club_dummy.jpg';
    final bool isNetwork = actualUrl.startsWith('http');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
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
                  child: Icon(Icons.favorite_border, color: Colors.white, size: 18.r),
                ),
              ],
            ),
            SizedBox(height: 5.h),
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
                SizedBox(width: 4.w),
                Expanded(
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
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRightColumn() {
    String locationText = club.location;
    if (booking != null) {
      locationText =
          '${booking!.club.address.city ?? ''}, ${booking!.club.address.state ?? ''}';
    }

    String reservedBy = booking?.reservedBy.name ?? 'Unknown';
    String sportType = booking?.sportType.name ?? 'Basketball';
    String requestStatusStr = booking?.requestStatus?.name.toUpperCase() ?? 'PAID';
    if (requestStatusStr == 'WAITING' ||
        requestStatusStr == 'WAITLISTCONFIRMED' ||
        requestStatusStr == 'REQUESTED' ||
        requestStatusStr == 'CONFIRMED' ||
        requestStatusStr == 'ACCEPTED') {
      requestStatusStr = 'Paid';
    } else {
      requestStatusStr = 'Paid';
    }

    String ratingStr =
        booking?.club.rating.toStringAsFixed(1) ??
        club.rating?.toStringAsFixed(1) ??
        '4.8';

    String coachName = booking?.coaches.isNotEmpty == true
        ? booking!.coaches.first.name
        : 'Elijah Scott';
    String coachEmail = 'Elijahscott@Gmail.Com';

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
                      if (booking != null && booking!.players.isNotEmpty)
                        PlayerAvatarRow(
                          players: booking!.players,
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
            // Reserved By & Coach Title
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
                          CircleAvatar(
                            radius: 10.r,
                            backgroundImage: const NetworkImage(
                              'https://i.pravatar.cc/150?img=47',
                            ),
                          ),
                          SizedBox(width: 4.w),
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
        // Bottom Row Badges
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildBadgeColumn(
                'Booking As',
                booking?.bookingAs ?? 'Owner',
                isOutline: true,
              ),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: _buildBadgeColumn('Sports Type', sportType, isOutline: true),
            ),
            SizedBox(width: 4.w),
            _buildBadgeColumn(
              'Request Status',
              requestStatusStr,
              isOutline: false,
              color: const Color(0xFFFF7A00),
              isStretched: false,
            ),
            SizedBox(width: 8.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                    return Icon(
                      iconData,
                      size: 8.sp,
                      color: Colors.amber,
                    );
                  }),
                ),
              ],
            ),
          ],
        ),
      ],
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
              backgroundImage: const NetworkImage('https://i.pravatar.cc/150?img=1'),
            ),
          ),
          Positioned(
            left: 12.w,
            child: CircleAvatar(
              radius: 10.r,
              backgroundImage: const NetworkImage('https://i.pravatar.cc/150?img=2'),
            ),
          ),
          Positioned(
            left: 24.w,
            child: CircleAvatar(
              radius: 10.r,
              backgroundImage: const NetworkImage('https://i.pravatar.cc/150?img=3'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeColumn(
    String title,
    String value, {
    bool isOutline = false,
    Color? color,
    bool isStretched = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 7.sp,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        SizedBox(height: 2.h),
        Container(
          width: isStretched ? double.infinity : null,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
          decoration: BoxDecoration(
            color: isOutline ? Colors.transparent : color,
            borderRadius: BorderRadius.circular(20.r),
            border: isOutline ? Border.all(color: const Color(0xFF37474F)) : null,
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
              if (bookingType != null && bookingType.isNotEmpty)
                _buildBookingTypePill(bookingType),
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

    String formatHHMM(String hhmm) =>
        hhmm.length == 4 ? "${hhmm.substring(0, 2)}:${hhmm.substring(2)}" : hhmm;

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
            ranges.add("${formatHHMM(currentStart)}-${formatHHMM(currentEnd!)}");
            currentStart = start;
            currentEnd = end;
          }
        }
        if (currentStart != null && currentEnd != null) {
          ranges.add("${formatHHMM(currentStart)}-${formatHHMM(currentEnd)}");
        }

        return " (${ranges.join(', ')})";
      } catch (_) {
        return " (${slots.join(', ')})";
      }
    }

    String extractHHMM(String dateTimeStr) {
      try {
        final clean = dateTimeStr.trim();
        final parts = clean.split(' ');
        if (parts.length >= 2) {
          final timeParts = parts[1].split(':');
          if (timeParts.length >= 2) {
            return "${timeParts[0].padLeft(2, '0')}${timeParts[1].padLeft(2, '0')}";
          }
        }
        final dt = DateTime.tryParse(clean);
        if (dt != null) {
          final hh = dt.hour.toString().padLeft(2, '0');
          final mm = dt.minute.toString().padLeft(2, '0');
          return "$hh$mm";
        }
      } catch (_) {}
      return '';
    }

    final Map<String, _ScheduleGroup> groups = {};

    for (final sched in booking.bookingSchedule) {
      final formattedDate = sched.slotDate;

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
        () => _ScheduleGroup(
          courtLabel: courtLabel,
          formattedDate: formattedDate,
        ),
      );

      final bCount = (sched.booked.count > 0
              ? sched.booked.count
              : sched.booked.slots.length)
          .toInt();
      final wCount = (sched.waiting.count > 0
              ? sched.waiting.count
              : sched.waiting.slots.length)
          .toInt();

      bool isWaitlistEntry = false;
      if (sched.waiting.count > 0 || sched.waiting.slots.isNotEmpty) {
        isWaitlistEntry = true;
      } else if (booking.requestStatus == BookingRequestStatus.waitListConfirmed) {
        if (booking.bookingSchedule.length > 1) {
          if (booking.firstSlotStart != null &&
              booking.firstSlotStart!.trim().isNotEmpty) {
            final startHHMM = extractHHMM(booking.firstSlotStart!);
            final schedStart = sched.booked.slots.isNotEmpty
                ? sched.booked.slots.first.split('_').first
                : '';
            if (startHHMM.isNotEmpty && schedStart.isNotEmpty) {
              isWaitlistEntry = (schedStart != startHHMM);
            } else {
              isWaitlistEntry = (sched != booking.bookingSchedule.first);
            }
          } else {
            isWaitlistEntry = (sched != booking.bookingSchedule.first);
          }
        } else {
          isWaitlistEntry = true;
        }
      }

      if (isWaitlistEntry) {
        group.waitingCount += (bCount + wCount);
        for (final s in sched.booked.slots) {
          if (!group.waitingSlots.contains(s)) group.waitingSlots.add(s);
        }
        for (final s in sched.waiting.slots) {
          if (!group.waitingSlots.contains(s)) group.waitingSlots.add(s);
        }
      } else {
        group.bookedCount += bCount;
        for (final s in sched.booked.slots) {
          if (!group.bookedSlots.contains(s)) group.bookedSlots.add(s);
        }
        group.waitingCount += wCount;
        for (final s in sched.waiting.slots) {
          if (!group.waitingSlots.contains(s)) group.waitingSlots.add(s);
        }
      }
    }

    if ((booking.confirmedSlots ?? 0) > 0 &&
        groups.values.every((g) => g.bookedCount == 0)) {
      groups.values.first.bookedCount = booking.confirmedSlots!;
    }
    if ((booking.totalWaitlistedSlots ?? 0) > 0 &&
        groups.values.every((g) => g.waitingCount == 0)) {
      groups.values.first.waitingCount = booking.totalWaitlistedSlots!;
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

      final bookedTime = formatTimeRange(group.bookedSlots);
      final waitingTime = formatTimeRange(group.waitingSlots);

      if (group.bookedCount > 0) {
        allSpans.add(
          TextSpan(
            text: ' • ',
            style: GoogleFonts.poppins(
              fontSize: 8.5.sp,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade500,
            ),
          ),
        );
        allSpans.add(
          TextSpan(
            text: '${group.bookedCount} Booked$bookedTime',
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
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade500,
            ),
          ),
        );
        allSpans.add(
          TextSpan(
            text: '${group.waitingCount} Waiting$waitingTime',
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
            if (bookingType != null && bookingType.isNotEmpty)
              _buildBookingTypePill(bookingType),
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
}

class _ScheduleGroup {
  final String courtLabel;
  final String formattedDate;
  int bookedCount = 0;
  final List<String> bookedSlots = [];
  int waitingCount = 0;
  final List<String> waitingSlots = [];

  _ScheduleGroup({required this.courtLabel, required this.formattedDate});
}


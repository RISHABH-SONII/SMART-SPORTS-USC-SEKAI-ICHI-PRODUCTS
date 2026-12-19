import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/common/models/club_item.dart' show formatImageUrl;
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/courts/models/main_club.dart';
import 'package:smart_sports/courts/widgets/court_full_slot_section.dart';
import 'package:smart_sports/courts/widgets/court_general_slot_section.dart';
import 'package:smart_sports/courts/widgets/court_priviledge_slots_section.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';

import '../models/branch.dart';
import '../models/court.dart';
import '../models/court_specific_models/court_schedule_response_model.dart';
import '../models/court_specific_models/court_show_by_id_response.dart';
import '../models/schedule.dart';
import '../models/slots_response.dart' show CalendarData, CourtCalendarPagination;
import '../models/sport.dart';
import '../providers/court_booking_provider.dart';
import 'booked_by_details_page.dart';

class CourtBookingPage extends ConsumerStatefulWidget {
  final Branch branch;
  final SportCourtResponse sport;
  final Schedule schedule;
  final Court court;
  final MainClub club;
  final DateTime selectedDate;

  const CourtBookingPage({
    super.key,
    required this.branch,
    required this.sport,
    required this.schedule,
    required this.court,
    required this.club,
    required this.selectedDate,
  });

  @override
  ConsumerState<CourtBookingPage> createState() => _CourtBookingPageState();
}

class _CourtBookingPageState extends ConsumerState<CourtBookingPage> {
  late DateTime _selectedDate;
  CourtShowByIdResponse? _lastCourtShowResponse;
  int _pageMonth = 0;
  String _calendarAction = 'prev';

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.selectedDate;
    final now = DateTime.now();
    _pageMonth = ((_selectedDate.year - now.year) * 12 + _selectedDate.month - now.month)
        .clamp(0, 5);
    if (_pageMonth > 0) _calendarAction = 'next';
  }

  void _openDetails(
    String courtLabel,
    String slotType,
    List<({String? time, CourtSlotOccupancy occupancy})> slots,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookedByDetailsPage(
          courtLabel: courtLabel,
          slotType: slotType,
          selectedDate: _selectedDate,
          slots: slots,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = _selectedDate;
    final date = DateFormat('yyyy-MM-dd').format(selectedDate);
    final action = _pageMonth == 0 ? 'prev' : _calendarAction;
    final pageMonth = action == 'next' ? _pageMonth - 1 : _pageMonth;
    final request = courtShowByIdProvider((
      scheduleId: widget.court.id,
      date: date,
      action: action,
      pageMonth: pageMonth,
    ));
    final result = ref.watch(request);
    final response = result.asData?.value;
    if (response?.court != null) _lastCourtShowResponse = response;

    final headerResponse = _lastCourtShowResponse;
    final showCourt = headerResponse?.court;
    final courtLabel = _courtLabel(response?.slots?.courtName ?? showCourt?.courtName);
    final schedule = response?.slots;
    final currency =
        showCourt?.branchCurrency ??
        schedule?.generalSlots.firstOrNull?.currency ??
        schedule?.privilegeSlots.firstOrNull?.currency;

    void openSlots(String type, List<CourtSlot> slots) {
      _openDetails(
        courtLabel,
        type,
        slots
            .map(
              (slot) => (
                time: slot.timeRange.replaceFirst('-', ' – '),
                occupancy: slot.occupancy,
              ),
            )
            .toList(),
      );
    }

    final String? error;
    if (result.hasError) {
      error = 'Could not load court slots for this date.';
    } else if (response != null && !response.success) {
      error = response.message.isEmpty ? 'Could not load court slots.' : response.message;
    } else if (response != null && showCourt == null) {
      error = 'Court details were unavailable.';
    } else if (schedule != null && schedule.date != date) {
      error = 'The court schedule returned a different date.';
    } else {
      error = null;
    }

    return Scaffold(
      appBar: const CustomAppBar(title: 'COURT BOOKING STATUS'),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showCourt != null)
              MobileCourtHeader(
                courtLabel: courtLabel,
                showCourt: showCourt,
                court: widget.court,
                club: widget.club,
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Booking Status',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
            ),
            MobileCalendarSection(
              selectedDate: selectedDate,
              calendarDetails: headerResponse?.calendarDetails ?? const [],
              pagination: headerResponse?.calendarPagination,
              pageMonth: _pageMonth,
              isLoading: result.isLoading,
              onMonthChanged: (params) {
                setState(() {
                  _pageMonth = params.pageMonth;
                  _calendarAction = params.action;
                });
              },
              onDateSelected: (date) => setState(() => _selectedDate = date),
            ),
            if (result.isLoading) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: _buildShimmerFullSlots(),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: _buildShimmerSlotsDisplay(),
              ),
            ] else if (error != null) ...[
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(error, textAlign: TextAlign.center),
              ),
              Center(
                child: TextButton(
                  onPressed: () => ref.invalidate(request),
                  child: const Text('Retry'),
                ),
              ),
            ] else if (schedule == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('No slots for this date.', textAlign: TextAlign.center),
              )
            else ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: CourtFullSlotSection(
                  fullSlots: response?.fullSlots,
                  schedule: schedule,
                  courtLabel: courtLabel,
                  currency: currency,
                  onSlotTap: (period, slot) => _openDetails(courtLabel, period, [
                    (
                      time: _fullSlotRange(
                        slot.startDate,
                        slot.endDate,
                        slot.startTime,
                        slot.endTime,
                      ),
                      occupancy: slot.occupancy,
                    ),
                  ]),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: CourtPrivilegeSlotsSection(
                  schedule: schedule,
                  courtLabel: courtLabel,
                  selectedDate: selectedDate,
                  currency: currency,
                  onSlotTap: (slots) => openSlots(AppStrings.privilegeSlots, slots),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                child: CourtGeneralSlotsSection(
                  schedule: schedule,
                  courtLabel: courtLabel,
                  selectedDate: selectedDate,
                  currency: currency,
                  onSlotTap: (slots) => openSlots(AppStrings.generalSlots, slots),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _courtLabel(String? apiName) {
    final name = apiName?.trim();
    if (name != null && name.isNotEmpty && double.tryParse(name) == null) {
      return name;
    }
    final courtName = widget.court.courtName.trim();
    return courtName.isNotEmpty && double.tryParse(courtName) == null
        ? courtName
        : '${AppStrings.courtLabel} ${widget.court.courtNo}';
  }

  String? _fullSlotRange(
    String? startDate,
    String? endDate,
    String? startTime,
    String? endTime,
  ) {
    final start = DateTime.tryParse(startDate ?? '');
    final end = DateTime.tryParse(endDate ?? '');
    final format = DateFormat.yMMMd();
    final days = [
      if (start != null) format.format(start),
      if (end != null && end != start) format.format(end),
    ].join(' – ');
    final hours = [
      startTime,
      endTime,
    ].whereType<String>().where((time) => time.isNotEmpty).join(' – ');
    final range = [days, hours].where((part) => part.isNotEmpty).join(' · ');
    return range.isEmpty ? null : range;
  }

  Widget _buildShimmerFullSlots() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        height: 180,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  Widget _buildShimmerSlotsDisplay() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Column(
        children: List.generate(
          2,
          (index) => Container(
            height: 90,
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}

class MobileCourtHeader extends StatelessWidget {
  final String courtLabel;
  final CourtShowCourtDetail showCourt;
  final Court court;
  final MainClub club;

  const MobileCourtHeader({
    super.key,
    required this.courtLabel,
    required this.showCourt,
    required this.court,
    required this.club,
  });

  Widget _courtImage() {
    final url =
        [
              showCourt.courtImgUrl,
              court.courtImgUrl,
              showCourt.clubLogoUrl,
              if (club.hasLogo) club.displayLogoUrl,
            ]
            .whereType<String>()
            .map((url) => url.trim())
            .firstWhere((url) => url.isNotEmpty, orElse: () => '');

    return url.isNotEmpty
        ? Image.network(
            url,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => _placeholder(),
          )
        : _placeholder();
  }

  Widget _placeholder() {
    return Image.asset('assets/images/club_dummy.jpg', fit: BoxFit.cover);
  }

  Widget _buildBlueStatPill(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 1),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFCBE4FB), Color(0xFFA1CDF5)],
            ),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0xFF3B82F6), width: 1),
          ),
          child: Text(
            val,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSchedulePills() {
    final schedules = showCourt.schedules.isNotEmpty
        ? showCourt.schedules.map(
            (slot) => (day: slot.scheduleDay, start: slot.startTime, end: slot.endTime),
          )
        : court.slotsDetails
              .expand((detail) => detail.slots)
              .map(
                (slot) => (
                  day: slot.scheduleDay,
                  start: slot.slotStartTime,
                  end: slot.slotEndTime,
                ),
              );

    final hours = <String, ({String start, String end})>{};
    for (final slot in schedules) {
      if (slot.start.isEmpty || slot.end.isEmpty) continue;
      final day = slot.day.toLowerCase().trim();
      final group = switch (day) {
        'saturday' => 'Saturday',
        'sunday' || 'national holiday' => 'Sunday & national holiday',
        _ => 'Weekdays',
      };
      final existing = hours[group];
      hours[group] = (
        start: existing == null || slot.start.compareTo(existing.start) < 0
            ? slot.start
            : existing.start,
        end: existing == null || slot.end.compareTo(existing.end) > 0
            ? slot.end
            : existing.end,
      );
    }

    if (hours.isEmpty) return const Text('Schedule hours unavailable');
    String displayTime(String time) =>
        time.length == 8 && time.endsWith(':00') ? time.substring(0, 5) : time;

    final scheduleItems = [
      for (final day in ['Weekdays', 'Saturday', 'Sunday & national holiday'])
        if (hours[day] case final period?)
          (day: day, time: '${displayTime(period.start)} – ${displayTime(period.end)}'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: scheduleItems.map((item) {
          return Container(
            margin: const EdgeInsets.only(right: 5),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFCBE4FB), Color(0xFFA1CDF5)],
              ),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFF3B82F6), width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.day,
                  style: const TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  item.time,
                  style: const TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOverlappingAvatars() {
    final coaches = showCourt.coaches.whereType<Map>().toList();
    if (coaches.isEmpty) {
      return const Text(
        'No Coaches',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Color(0xFF64748B),
        ),
      );
    }

    const size = 24.0;
    const step = size * 0.75;
    const maxItems = 4;
    final hasMore = coaches.length > maxItems;
    final visibleCount = hasMore ? maxItems - 1 : coaches.length;
    final totalItems = hasMore ? maxItems : visibleCount;

    return SizedBox(
      height: size,
      width: size + (totalItems - 1) * step,
      child: Stack(
        children: [
          for (var index = 0; index < visibleCount; index++)
            Positioned(
              left: index * step,
              child: _buildCoachAvatar(coaches[index], size),
            ),
          if (hasMore)
            Positioned(
              left: visibleCount * step,
              child: _buildCoachAvatarCircle(
                size,
                _buildCoachAvatarText('+${coaches.length - visibleCount}', size),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCoachAvatar(Map coach, double size) {
    final firstName = coach['firstname'] ?? coach['first_name'] ?? '';
    final lastName = coach['lastname'] ?? coach['last_name'] ?? '';
    final name = [coach['coach_name'], coach['name'], '$firstName $lastName']
        .whereType<String>()
        .map((value) => value.trim())
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');

    final words = name.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
    final initials = words.isEmpty
        ? '?'
        : words.length == 1
        ? words.first.characters.first.toUpperCase()
        : '${words.first.characters.first}${words.last.characters.first}'.toUpperCase();
    final fallback = _buildCoachAvatarText(initials, size);

    final rawUrl =
        [
              coach['coach_image'],
              coach['company_image_url'],
              coach['company_logo_url'],
              coach['company_logo'],
              coach['img_url'],
              coach['image_url'],
              coach['imageUrl'],
              coach['image'],
            ]
            .whereType<String>()
            .map((value) => value.trim())
            .firstWhere(
              (value) => value.isNotEmpty && value.toLowerCase() != 'null',
              orElse: () => '',
            );
    final url = formatImageUrl(rawUrl);
    final uri = Uri.tryParse(url);
    final showPhoto =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        !uri.path.toLowerCase().endsWith('/images/sign_in_bg.webp');

    return Tooltip(
      message: name.isEmpty ? 'Coach' : name,
      child: _buildCoachAvatarCircle(
        size,
        showPhoto
            ? Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
                frameBuilder: (_, child, frame, synchronous) =>
                    synchronous || frame != null ? child : fallback,
              )
            : fallback,
      ),
    );
  }

  Widget _buildCoachAvatarText(String label, double size) {
    return Center(
      child: Text(
        label,
        style: TextStyle(
          fontSize: size * 0.35,
          fontWeight: FontWeight.w700,
          color: const Color(0xFF1E293B),
        ),
      ),
    );
  }

  Widget _buildCoachAvatarCircle(double size, Widget child) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFCBE4FB), Color(0xFFA1CDF5)],
        ),
        border: Border.all(color: Colors.white, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 2,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final available = showCourt.scheduleStatus.toLowerCase() == 'available';
    final guestCapVal = [showCourt.guestSeatingCapacity, showCourt.schedule?.capacity]
        .whereType<String>()
        .map((value) => value.trim())
        .firstWhere((value) => value.isNotEmpty, orElse: () => '—');

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        gradient: AppTheme.onboardingCardGradient,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Left: Court Image with Heart Icon ──
                SizedBox(
                  width: 85,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(fit: StackFit.expand, children: [_courtImage()]),
                  ),
                ),
                const SizedBox(width: 8),

                // ── Right: Content ──
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      // Court name + availability dot
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              courtLabel.toLowerCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: available
                                  ? const Color(0xFF22C55E)
                                  : const Color(0xFFEF4444),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            available ? 'Available' : 'Booked',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),

                      // Stat pills row
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          children: [
                            _buildBlueStatPill('Max Players', '${showCourt.maxPlayers}'),
                            const SizedBox(width: 8),
                            _buildBlueStatPill('Max Team', '${showCourt.maxTeams}'),
                            const SizedBox(width: 8),
                            _buildBlueStatPill('Guest Cap', guestCapVal),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),

                      // Schedule label
                      const Text(
                        'Schedule',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 1),

                      // Schedule pills (Weekdays / Saturday / Sunday)
                      _buildSchedulePills(),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── COACH overlay (top-right) ──
          Positioned(
            top: 0,
            right: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'COACH',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 1),
                _buildOverlappingAvatars(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MobileCalendarSection extends StatefulWidget {
  final DateTime selectedDate;
  final List<CalendarData> calendarDetails;
  final CourtCalendarPagination? pagination;
  final ValueChanged<DateTime> onDateSelected;
  final int pageMonth;
  final bool isLoading;
  final ValueChanged<({String action, int pageMonth})> onMonthChanged;

  const MobileCalendarSection({
    super.key,
    required this.selectedDate,
    required this.calendarDetails,
    this.pagination,
    required this.onDateSelected,
    required this.pageMonth,
    required this.isLoading,
    required this.onMonthChanged,
  });

  @override
  State<MobileCalendarSection> createState() => _MobileCalendarSectionState();
}

class _MobileCalendarSectionState extends State<MobileCalendarSection> {
  late DateTime _currentDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentDate = DateTime(now.year, now.month + widget.pageMonth);
  }

  @override
  void didUpdateWidget(covariant MobileCalendarSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageMonth != widget.pageMonth) {
      final now = DateTime.now();
      setState(() {
        _currentDate = DateTime(now.year, now.month + widget.pageMonth);
      });
    }
  }

  bool _canGoNext() =>
      !widget.isLoading && (widget.pagination?.hasNext ?? widget.pageMonth < 5);
  bool _canGoPrev() =>
      !widget.isLoading && widget.pageMonth > 0 && (widget.pagination?.hasPrev ?? true);

  void _goNext() {
    if (!_canGoNext()) return;
    final newPageMonth = widget.pageMonth + 1;
    widget.onMonthChanged((action: 'next', pageMonth: newPageMonth));
  }

  void _goPrev() {
    if (!_canGoPrev()) return;
    final newPageMonth = widget.pageMonth - 1;
    widget.onMonthChanged((action: 'prev', pageMonth: newPageMonth));
  }

  CalendarData? _findCalendarData(DateTime date) {
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    for (final day in widget.calendarDetails) {
      if (day.date == dateStr) return day;
    }
    return null;
  }

  Color _getApiDateColor(CalendarData day) {
    final colorCode = day.colorCode?.trim();

    if (colorCode == null || colorCode.isEmpty) return Colors.transparent;

    if (colorCode.startsWith('#')) return _parseHexColor(colorCode);

    switch (colorCode.toLowerCase()) {
      case 'orange':
        return Colors.orange;
      case 'red':
        return Colors.red;
      case 'green':
        return const Color(0xFF008000);
      case 'blue':
        return const Color(0xFF007BFF);
      case 'grey':
      case 'gray':
        return const Color(0xFFB0B0B0);
      case 'yellow':
        return const Color(0xFFFFFF00);
      default:
        return Colors.transparent;
    }
  }

  bool _isYellowOrLightColor(Color color) {
    if (color == Colors.transparent) return false;
    // Check for yellow/amber tones (high red & green, low blue)
    final bool isYellow = color.r > 0.7 && color.g > 0.6 && color.b < 0.45;
    // Check luminance (> 0.55 means a light background where white text has poor contrast)
    return isYellow || color.computeLuminance() > 0.55;
  }

  Color _parseHexColor(String hex) {
    hex = hex.replaceAll('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    final value = hex.length == 8 ? int.tryParse(hex, radix: 16) : null;
    return value == null ? Colors.transparent : Color(value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity < -300) _goNext();
        if (velocity > 300) _goPrev();
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: AppTheme.selectionGradient,
          border: Border.all(color: AppTheme.white),
          boxShadow: [
            BoxShadow(
              color: AppTheme.black.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 0),
            ),
          ],
        ),
        child: Column(
          children: [
            _buildMonthNavigation(),
            const SizedBox(height: 12),
            _buildCalendarGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthNavigation() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                DateFormat('MMMM yyyy').format(_currentDate),
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
                maxLines: 1,
              ),
            ),
          ),
          Row(
            children: [
              IconButton(
                onPressed: _canGoPrev() ? _goPrev : null,
                icon: Icon(
                  Icons.chevron_left,
                  size: 24,
                  color: _canGoPrev() ? Colors.black87 : Colors.grey.shade400,
                ),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
              const SizedBox(width: 20),
              IconButton(
                onPressed: _canGoNext() ? _goNext : null,
                icon: Icon(
                  Icons.chevron_right,
                  size: 24,
                  color: _canGoNext() ? Colors.black87 : Colors.grey.shade400,
                ),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final firstDayOfMonth = DateTime(_currentDate.year, _currentDate.month, 1);
    final int startOffset = firstDayOfMonth.weekday % 7;
    final firstDayOfGrid = firstDayOfMonth.subtract(Duration(days: startOffset));
    final lastDayOfMonth = DateTime(_currentDate.year, _currentDate.month + 1, 0);
    final int totalDaysInGrid = startOffset + lastDayOfMonth.day;
    final int totalRows = (totalDaysInGrid / 7).ceil();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Column(
      children: [
        // Weekday headers
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa']
                .map(
                  (day) => Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),

        // Date rows
        ...List.generate(totalRows, (week) {
          return Row(
            children: List.generate(7, (day) {
              final currentDayDate = firstDayOfGrid.add(Duration(days: week * 7 + day));
              final normalizedDate = DateTime(
                currentDayDate.year,
                currentDayDate.month,
                currentDayDate.day,
              );

              final isCurrentMonth =
                  normalizedDate.month == _currentDate.month &&
                  normalizedDate.year == _currentDate.year;

              // Show shimmer cells for the current month while loading new data
              if (widget.isLoading && isCurrentMonth) {
                return Expanded(
                  child: Shimmer.fromColors(
                    baseColor: Colors.grey[300]!,
                    highlightColor: Colors.grey[100]!,
                    child: Container(
                      height: 34,
                      margin: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                );
              }

              final isSelected =
                  widget.selectedDate.year == normalizedDate.year &&
                  widget.selectedDate.month == normalizedDate.month &&
                  widget.selectedDate.day == normalizedDate.day;

              final bool isPastDate = normalizedDate.isBefore(today);

              final apiData = _findCalendarData(normalizedDate);

              // Show cell if it is in the current month or API has data for it
              final bool isVisible = isCurrentMonth || apiData != null;

              Color dayColor = Colors.transparent;
              Color textColor = Colors.black87;

              if (isVisible) {
                if (apiData != null) {
                  dayColor = _getApiDateColor(apiData);
                  if (dayColor == Colors.transparent) {
                    textColor = Colors.black87;
                  } else if (_isYellowOrLightColor(dayColor)) {
                    textColor = Colors.black;
                  } else {
                    textColor = Colors.white;
                  }
                } else if (isPastDate) {
                  // Past date with no API data → grey
                  dayColor = const Color(0xFFB0B0B0);
                  textColor = Colors.white;
                } else {
                  // Today or future date in current month with no API data → default styling
                  dayColor = Colors.transparent;
                  textColor = Colors.black87;
                }
              }

              return Expanded(
                child: GestureDetector(
                  onTap: isVisible ? () => widget.onDateSelected(normalizedDate) : null,
                  child: Container(
                    height: 34,
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: isVisible ? dayColor : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                      border: isSelected && isVisible
                          ? Border.all(color: const Color(0xFF007BFF), width: 2)
                          : null,
                      boxShadow: isSelected && isVisible
                          ? [
                              BoxShadow(
                                color: const Color(0xFF007BFF).withValues(alpha: 0.4),
                                blurRadius: 6,
                                spreadRadius: 0.5,
                              ),
                            ]
                          : null,
                    ),
                    child: isVisible
                        ? Center(
                            child: Text(
                              normalizedDate.day.toString().padLeft(2, '0'),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.montserrat(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0,
                                color: textColor,
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
              );
            }),
          );
        }),
      ],
    );
  }
}

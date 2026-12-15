import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/bookings/models/full_slots_response_model.dart';
import 'package:smart_sports/bookings/providers/booking_provider.dart';
import 'package:smart_sports/bookings/screens/un_used_screens/payment_details_screen.dart';
import 'package:smart_sports/bookings/services/reservation_timer_manager.dart';
import 'package:smart_sports/bookings/widgets/slot_expiration_dialog.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/main.dart';
import 'package:smart_sports/shared/widgets/booking_step_bar.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';

import '../../../role_specific/common/role_router.dart';

class TeamDefinitionScreen extends ConsumerStatefulWidget {
  final String selectedClub;
  final String selectedSport;
  final String selectedArea;
  final DateTime selectedDate;
  final RangeValues distanceRange;
  final UserRole? role;
  final Map<String, dynamic>? bookingRequestData;

  const TeamDefinitionScreen({
    super.key,
    required this.selectedClub,
    required this.selectedSport,
    required this.selectedArea,
    required this.selectedDate,
    required this.distanceRange,
    this.role,
    this.bookingRequestData,
  });

  @override
  ConsumerState<TeamDefinitionScreen> createState() => _TeamDefinitionScreenState();
}

class _TeamDefinitionScreenState extends ConsumerState<TeamDefinitionScreen> {
  bool allowGuests = true;
  int maxGuests = 100;
  int guestsInviting = 100;
  List<Team> teams = [
    Team(name: 'Team 1', time: '9:00 AM', players: ['Player 1', 'Player 2', 'Player 3']),
    Team(name: 'Team 2', time: '9:00 AM', players: ['Player 1', 'Player 2', 'Player 3']),
  ];

  late List<bool> selectedBookings;
  late final List<Map<String, dynamic>> dynamicBookings;
  bool _isBooking = false;
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();

  @override
  void dispose() {
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    dynamicBookings = _parseBookingsFromPayload();
    int totalItems = 0;
    for (var b in dynamicBookings) {
      totalItems += (b['items'] as List).length;
    }
    selectedBookings = List.filled(totalItems, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE2F0F9),
      appBar: CustomAppBar(
        title: 'Team Definition',
        role: widget.role,
        backgroundColor: const Color(0xFFE2F0F9),
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE2F0F9), Color(0xFFC7DDF0)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Scrollbar(
                      controller: _verticalScrollController,
                      thumbVisibility: true,
                      thickness: 5,
                      radius: const Radius.circular(8),
                      child: SingleChildScrollView(
                        controller: _verticalScrollController,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: constraints.maxHeight),
                          child: IntrinsicHeight(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16.0,
                                vertical: 12.0,
                              ),
                              child: Column(
                                children: [
                                  // Define Teams Section
                                  Expanded(child: _buildDefineTeamsSection(context)),
                                  const SizedBox(height: 20),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 24.0),
                child: BookingStepBar(
                  role: widget.role,
                  isNextActive: !_isBooking && teams.length >= 2,
                  onCancel: () => Navigator.of(context).pop(),
                  onPrevious: () => Navigator.of(context).pop(),
                  onNext: _handleBook,
                  showPrevious: true,
                  nextText: 'Next',
                  showNextIcon: false,
                ),
              ),
            ],
          ),
          if (_isBooking)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDefineTeamsSection(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double gap = 40.0;
    double colWidth = (screenWidth - 24 - gap) / 2;
    if (colWidth < 160) colWidth = 160;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Define Teams',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1B263B),
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Max Teams Allowed 3',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Max Players 32',
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: teams.length < 3 ? _addTeam : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2A3B5A),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Add Team',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Teams List
        teams.isEmpty
            ? Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 34.0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 16),
                    decoration: BoxDecoration(
                      gradient: AppTheme.collapseArrowGradient,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.group_off_outlined,
                          size: 48,
                          color: const Color(0xFF1B263B).withOpacity(0.6),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No Teams Defined',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1B263B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Please add at least 2 teams to proceed.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF1B263B).withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : Scrollbar(
                controller: _horizontalScrollController,
                thumbVisibility: true,
                thickness: 5,
                radius: const Radius.circular(8),
                child: SingleChildScrollView(
                  controller: _horizontalScrollController,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(bottom: 12),
                  clipBehavior: Clip.none,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: teams.asMap().entries.map((entry) {
                      int teamIndex = entry.key;
                      Team team = entry.value;
                      return Container(
                        width: colWidth,
                        margin: EdgeInsets.only(
                          right: teamIndex < teams.length - 1 ? gap : 0,
                        ),
                        child: _buildTeamColumn(team, teamIndex),
                      );
                    }).toList(),
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildTeamColumn(Team team, int teamIndex) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Team Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              team.name,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1B263B),
              ),
            ),
            GestureDetector(
              onTap: () => _removeTeam(team),
              child: Image.asset(
                'assets/icons/delete_icon.png',
                width: 20,
                height: 20,
                color: const Color(
                  0xFF1B263B,
                ), // optional, if the icon allows color tinting
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Team Name Input
        TextFormField(
          initialValue: team.name,
          onChanged: (value) => team.name = value,
          style: GoogleFonts.poppins(fontSize: 12, color: Colors.black87),
          decoration: InputDecoration(
            hintText: 'Team Name',
            hintStyle: GoogleFonts.poppins(color: Colors.grey.shade400),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF1B263B), width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF1B263B), width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Color(0xFF1B263B), width: 1),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Players Section Header
        Text(
          '${team.name} Players',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1B263B),
          ),
        ),
        const SizedBox(height: 12),

        // Player Input Fields
        ...team.players.asMap().entries.map((entry) {
          int index = entry.key;
          String player = entry.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                TextFormField(
                  initialValue: player,
                  onChanged: (value) => team.players[index] = value,
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.black87),
                  decoration: InputDecoration(
                    hintText: 'Player ${index + 1}',
                    hintStyle: GoogleFonts.poppins(color: Colors.grey.shade400),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF1B263B), width: 1),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF1B263B), width: 1),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF1B263B), width: 1),
                    ),
                  ),
                ),
                if (teamIndex > 0)
                  Positioned(
                    left: -34, // Centered in the 40px gap
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        gradient: AppTheme.collapseArrowGradient,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1B263B),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),

        const SizedBox(height: 8),

        // Add Player Button
        Center(
          child: ElevatedButton(
            onPressed: team.players.length < 4 ? () => _addPlayer(team) : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2A3B5A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            ),
            child: Text(
              'Add Player',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }

  void _removeTeam(Team team) {
    setState(() {
      teams.remove(team);
    });
  }

  void _addTeam() {
    setState(() {
      teams.add(
        Team(name: 'Team ${teams.length + 1}', time: '9:00 AM', players: ['Player 1']),
      );
    });
  }

  void _addPlayer(Team team) {
    setState(() {
      team.players.add('Player ${team.players.length + 1}');
    });
  }

  Future<void> _handleBook() async {
    final selectedCount = selectedBookings.where((selected) => selected).length;

    if (selectedCount == 0) {
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            'Please select at least one booking to pay',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      return;
    }

    setState(() {
      _isBooking = true;
    });

    try {
      final resolvedPayload = await _buildFinalBookingPayload();
      if (resolvedPayload == null) {
        throw Exception('Invalid booking data');
      }

      // Check if reservation is still active
      final isReservationActive = ReservationTimerManager().isReservationActive(
        resolvedPayload,
      );
      if (!isReservationActive) {
        setState(() {
          _isBooking = false;
        });
        if (mounted) {
          SlotExpirationDialog.show(context);
        }
        return;
      }

      debugPrint('=== Submitting Booking Payload directly from TeamDefinitionScreen ===');
      final booking = await ref
          .read(bookingRepositoryProvider)
          .createBooking(resolvedPayload);
      debugPrint('Booking created successfully: ${booking.bookingId}');
      ReservationTimerManager().markAsCompleted(resolvedPayload);
      if (widget.bookingRequestData != null) {
        ReservationTimerManager().markAsCompleted(widget.bookingRequestData!);
      }

      if (!mounted) return;
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text('Booking processed successfully!', style: GoogleFonts.poppins()),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );

      // Reset state and navigate to payment details screen
      setState(() {
        _isBooking = false;
      });
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => PaymentDetailsScreen(
            selectedClub: widget.selectedClub,
            selectedSport: widget.selectedSport,
            selectedArea: widget.selectedArea,
            selectedDate: widget.selectedDate,
            distanceRange: widget.distanceRange,
            role: widget.role,
            bookingRequestData: resolvedPayload,
            bookingId: booking.bookingId,
          ),
        ),
      );
    } catch (e) {
      setState(() {
        _isBooking = false;
      });
      if (!mounted) return;
      scaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text('Error preparing booking: $e', style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  List<Map<String, dynamic>> _parseBookingsFromPayload() {
    final payload = widget.bookingRequestData;
    if (payload == null || payload.isEmpty) {
      return [];
    }

    final List<dynamic> slotsList = [];
    final rawSlots = payload['selected_slotes'];
    if (rawSlots is List) {
      slotsList.addAll(rawSlots);
    } else if (rawSlots is Map) {
      if (rawSlots['available'] is List) {
        slotsList.addAll(rawSlots['available']);
      }
      if (rawSlots['waiting'] is List) {
        slotsList.addAll(rawSlots['waiting']);
      }
    }

    // Determine if it is multiple slot / recurring flow
    final isMultipleSlot =
        payload['is_multiple_slot'] == 1 || payload['is_multiple_slot'] == '1';

    // Group slots by date
    final Map<String, List<Map<String, dynamic>>> grouped = {};

    if (isMultipleSlot) {
      final slotType = payload['slot_type']?.toString().toLowerCase();
      final monthType = payload['month_type']?.toString();
      final List<DateTime> targetDates = [];

      DateTime? parseMonthStr(String? dateStr, {bool isEnd = false}) {
        if (dateStr == null || dateStr.isEmpty) return null;
        final parts = dateStr.split('-');
        if (parts.length == 2) {
          final year = int.tryParse(parts[0]);
          final month = int.tryParse(parts[1]);
          if (year != null && month != null) {
            if (isEnd) {
              return DateTime(year, month + 1, 0);
            } else {
              return DateTime(year, month, 1);
            }
          }
        }
        try {
          return DateTime.parse(dateStr);
        } catch (_) {
          return null;
        }
      }

      if (slotType == 'every month') {
        if (monthType == 'fixed_dates') {
          if (payload['fixed_dates'] is List) {
            for (final dateStr in payload['fixed_dates']) {
              try {
                targetDates.add(DateTime.parse(dateStr.toString()));
              } catch (_) {}
            }
          }
        } else if (monthType == 'fixed_days_of_weeks' || payload['fixed_weeks'] != null) {
          final startMonth = parseMonthStr(payload['start_date']?.toString());
          final endMonth = parseMonthStr(payload['end_date']?.toString(), isEnd: true);

          if (startMonth != null && endMonth != null && payload['fixed_weeks'] is Map) {
            final fixedWeeks = payload['fixed_weeks'] as Map;
            DateTime currentMonth = DateTime(startMonth.year, startMonth.month, 1);
            final limitMonth = DateTime(endMonth.year, endMonth.month, 1);

            while (currentMonth.isBefore(limitMonth) ||
                currentMonth.isAtSameMomentAs(limitMonth)) {
              final year = currentMonth.year;
              final month = currentMonth.month;
              final lastDay = DateTime(year, month + 1, 0).day;
              final Map<int, int> weekdayCounts = {};

              for (int d = 1; d <= lastDay; d++) {
                final date = DateTime(year, month, d);
                final weekday = date.weekday;
                final dayNamesMap = {
                  1: 'monday',
                  2: 'tuesday',
                  3: 'wednesday',
                  4: 'thursday',
                  5: 'friday',
                  6: 'saturday',
                  7: 'sunday',
                };
                final dayName = dayNamesMap[weekday]!;
                weekdayCounts[weekday] = (weekdayCounts[weekday] ?? 0) + 1;
                final occIndex = weekdayCounts[weekday]!;

                final weekList =
                    fixedWeeks[occIndex.toString()] ??
                    fixedWeeks[occIndex] ??
                    fixedWeeks['week_$occIndex'] ??
                    fixedWeeks['week $occIndex'] ??
                    fixedWeeks['${occIndex}st Week'] ??
                    fixedWeeks['${occIndex}nd Week'] ??
                    fixedWeeks['${occIndex}rd Week'] ??
                    fixedWeeks['${occIndex}th Week'];

                bool isSelected = false;
                if (weekList is List) {
                  final lowerWeekList = weekList
                      .map((e) => e.toString().toLowerCase().trim())
                      .toList();
                  if (lowerWeekList.contains(dayName)) {
                    isSelected = true;
                  }
                }

                if (!isSelected && occIndex == 1) {
                  final prevMonthDate = DateTime(year, month - 1, 1);
                  final startMonthDate = DateTime(startMonth.year, startMonth.month, 1);
                  if (!prevMonthDate.isBefore(startMonthDate)) {
                    int prevOccs = 0;
                    final lastDayOfPrevMonth = DateTime(year, month, 0).day;
                    for (int pd = 1; pd <= lastDayOfPrevMonth; pd++) {
                      if (DateTime(year, month - 1, pd).weekday == weekday) {
                        prevOccs++;
                      }
                    }
                    if (prevOccs == 4) {
                      final prevWeek5List =
                          fixedWeeks['5'] ??
                          fixedWeeks[5] ??
                          fixedWeeks['week_5'] ??
                          fixedWeeks['week 5'] ??
                          fixedWeeks['5th Week'];
                      if (prevWeek5List is List) {
                        final lowerPrevWeek5List = prevWeek5List
                            .map((e) => e.toString().toLowerCase().trim())
                            .toList();
                        if (lowerPrevWeek5List.contains(dayName)) {
                          isSelected = true;
                        }
                      }
                    }
                  }
                }

                if (isSelected) {
                  if (!date.isBefore(startMonth) && !date.isAfter(endMonth)) {
                    targetDates.add(date);
                  }
                }
              }
              currentMonth = DateTime(year, month + 1, 1);
            }
          }
        }
      } else {
        DateTime start = widget.selectedDate;
        if (payload['start_date'] != null) {
          try {
            start = DateTime.parse(payload['start_date'].toString());
          } catch (_) {}
        }
        DateTime end = start.add(const Duration(days: 7));
        if (payload['end_date'] != null) {
          try {
            end = DateTime.parse(payload['end_date'].toString());
          } catch (_) {}
        }

        List<String> days = [];
        if (payload['days'] is List) {
          days = (payload['days'] as List).map((e) => e.toString()).toList();
        }

        if (days.isEmpty) {
          days = [DateFormat('EEEE').format(widget.selectedDate)];
        }

        for (int i = 0; i <= end.difference(start).inDays; i++) {
          final date = start.add(Duration(days: i));
          final dayName = DateFormat('EEEE').format(date).toLowerCase();
          if (days.map((d) => d.toLowerCase().trim()).contains(dayName)) {
            targetDates.add(date);
          }
        }
      }

      if (targetDates.isEmpty) {
        targetDates.add(widget.selectedDate);
      }

      // Replicate the selected courts for each recurring date
      for (final date in targetDates) {
        final formattedDate = DateFormat('E, MMMM d ,y').format(date);
        if (!grouped.containsKey(formattedDate)) {
          grouped[formattedDate] = [];
        }

        for (var slot in slotsList) {
          if (slot is! Map) continue;
          final courtId = slot['court_id'] ?? 0;
          final courtNo = slot['court_no'] ?? courtId;
          final price = (slot['per_slot_amt'] ?? slot['price'] ?? 0) as num;
          final slotsCount = (slot['no_slots'] ?? slot['slots'] ?? 1) as num;
          final total =
              (slot['total_amt'] ?? slot['total'] ?? (price * slotsCount)) as num;
          final discountAmt = (slot['discount_amt'] ?? 0.0) as num;
          final discountPercent = (slot['discount'] ?? 0.0) as num;

          grouped[formattedDate]!.add({
            'name': 'Court $courtNo',
            'price': price.toInt(),
            'slots': slotsCount.toInt(),
            'total': total.toInt(),
            'discount': discountPercent.toDouble(),
            'discount_amt': discountAmt.toDouble(),
          });
        }
      }
    } else {
      // Single slot flow: each slot specifies its own date
      for (var slot in slotsList) {
        if (slot is! Map) continue;

        final rawDate =
            slot['slot_date'] ??
            slot['date'] ??
            DateFormat('yyyy-MM-dd').format(widget.selectedDate);
        String formattedDate = rawDate.toString();
        try {
          final parsedDate = DateTime.parse(rawDate.toString());
          formattedDate = DateFormat('E, MMMM d ,y').format(parsedDate);
        } catch (_) {}

        final courtId = slot['court_id'] ?? 0;
        final courtNo = slot['court_no'] ?? courtId;
        final price = (slot['per_slot_amt'] ?? slot['price'] ?? 0) as num;
        final slotsCount = (slot['no_slots'] ?? slot['slots'] ?? 1) as num;
        final total = (slot['total_amt'] ?? slot['total'] ?? (price * slotsCount)) as num;
        final discountAmt = (slot['discount_amt'] ?? 0.0) as num;
        final discountPercent = (slot['discount'] ?? 0.0) as num;

        if (!grouped.containsKey(formattedDate)) {
          grouped[formattedDate] = [];
        }

        grouped[formattedDate]!.add({
          'name': 'Court $courtNo',
          'price': price.toInt(),
          'slots': slotsCount.toInt(),
          'total': total.toInt(),
          'discount': discountPercent.toDouble(),
          'discount_amt': discountAmt.toDouble(),
        });
      }
    }

    final List<dynamic> selectedCoachesList = [];
    if (payload['selected_coaches'] is List) {
      selectedCoachesList.addAll(payload['selected_coaches']);
    }

    final noCoaches = int.tryParse(payload['no_coach_request']?.toString() ?? '0') ?? 0;
    final dates = grouped.keys.toList();
    if (dates.isNotEmpty) {
      if (selectedCoachesList.isNotEmpty) {
        for (final dateKey in dates) {
          int slotsCount = 1;
          final dateItems = grouped[dateKey] ?? [];
          if (dateItems.isNotEmpty) {
            slotsCount = dateItems.first['slots'] ?? 1;
          }

          for (final coach in selectedCoachesList) {
            if (coach is! Map) continue;
            final price = (coach['price'] ?? 0) as num;
            final total = price * slotsCount;
            grouped[dateKey]!.add({
              'name': coach['name'] ?? 'Coach',
              'email': coach['email'] ?? '',
              'price': price.toInt(),
              'slots': slotsCount.toInt(),
              'total': total.toInt(),
              'discount_amt': 0.0,
            });
          }
        }
      } else if (noCoaches > 0) {
        for (int i = 0; i < noCoaches; i++) {
          final dateKey = dates[i % dates.length];
          int slotsCount = 1;
          final dateItems = grouped[dateKey] ?? [];
          if (dateItems.isNotEmpty) {
            slotsCount = dateItems.first['slots'] ?? 1;
          }

          grouped[dateKey]!.add({
            'name': 'Requested Coach',
            'email': '',
            'price': 0,
            'slots': slotsCount,
            'total': 0,
            'discount_amt': 0.0,
          });
        }
      }
    }

    final List<Map<String, dynamic>> result = [];
    grouped.forEach((date, items) {
      result.add({'date': date, 'items': items});
    });

    return result;
  }

  Future<Map<String, dynamic>?> _buildFinalBookingPayload() async {
    final payload = widget.bookingRequestData;
    if (payload == null) return null;

    final finalPayload = Map<String, dynamic>.from(payload);

    final List<dynamic> rawSelectedSlots = [];
    final rawSlots = finalPayload['selected_slotes'];
    if (rawSlots is List) {
      rawSelectedSlots.addAll(rawSlots);
    } else if (rawSlots is Map) {
      if (rawSlots['available'] is List) {
        rawSelectedSlots.addAll(rawSlots['available']);
      }
      if (rawSlots['waiting'] is List) {
        rawSelectedSlots.addAll(rawSlots['waiting']);
      }
    }
    final List<Map<String, dynamic>> finalSlots = [];

    // Extract Dates
    final List<String> bookingDates = [];
    final dateRanges = finalPayload['date_ranges'] as List? ?? [];
    if (dateRanges.isNotEmpty) {
      for (final range in dateRanges) {
        if (range is! Map) continue;
        final startStr = range['start_date']?.toString();
        final endStr = range['end_date']?.toString();
        if (startStr != null && startStr.isNotEmpty) {
          if (endStr != null && endStr.isNotEmpty) {
            try {
              final startDt = DateTime.parse(startStr);
              final endDt = DateTime.parse(endStr);
              for (int i = 0; i <= endDt.difference(startDt).inDays; i++) {
                bookingDates.add(
                  DateFormat('yyyy-MM-dd').format(startDt.add(Duration(days: i))),
                );
              }
            } catch (_) {
              bookingDates.add(startStr);
            }
          } else {
            bookingDates.add(startStr);
          }
        }
      }
    } else {
      bookingDates.add(DateFormat('yyyy-MM-dd').format(widget.selectedDate));
    }

    final slotType = finalPayload['slot_type']?.toString();

    // 1. Check if we need to resolve slot times using fullSlotsDataProvider
    if (finalPayload['is_multiple_slot'] == 0 &&
        (slotType == 'full_day' || slotType == 'full_week' || slotType == 'full_month')) {
      final sportId = int.tryParse(finalPayload['sport_id']?.toString() ?? '') ?? 0;
      final branchId = int.tryParse(finalPayload['branch_id']?.toString() ?? '') ?? 0;
      final datesStr = finalPayload['_requestDatesStr']?.toString();
      final weeksStr = finalPayload['_requestWeeksStr']?.toString();
      final monthsStr = finalPayload['_requestMonthsStr']?.toString();

      debugPrint('=== Re-fetching Full Slots for API Payload resolving ===');
      debugPrint(
        'sportId=$sportId, branchId=$branchId, dates=$datesStr, weeks=$weeksStr, months=$monthsStr',
      );

      if (sportId > 0 && branchId > 0) {
        try {
          final slotsResponse = await ref.read(
            fullSlotsDataProvider((
              sportId: sportId,
              branchId: branchId,
              dates: datesStr,
              weeks: weeksStr,
              months: monthsStr,
            )).future,
          );

          for (final slot in rawSelectedSlots) {
            if (slot is! Map) continue;
            final courtId = int.tryParse(slot['court_id']?.toString() ?? '0') ?? 0;
            final isPrivilege =
                int.tryParse(slot['is_privilege']?.toString() ?? '0') ?? 0;
            final guestCount =
                int.tryParse(slot['no_guest_inviting']?.toString() ?? '0') ?? 0;
            final isWaitingVal = slot['isWaiting'] ?? slot['is_waiting'] ?? false;

            // Fetch and aggregate slot times for each day
            for (final dateStr in bookingDates) {
              final dayCategory = _getSelectedCategoryLocal(
                slotsResponse,
                dateStr,
                courtId,
                slotType ?? '',
              );
              final List<Map<String, String>> slotTimes = [];
              if (dayCategory?.slots != null) {
                for (final slotItem in dayCategory!.slots!) {
                  final slotTimeStr = slotItem.slotTime;
                  if (slotTimeStr != null && slotTimeStr.isNotEmpty) {
                    final bool isSlotAvailable =
                        slotItem.isAvailable == true &&
                        slotItem.isBooked != true &&
                        slotItem.isReserved != true;
                    if ((isWaitingVal && !isSlotAvailable) ||
                        (!isWaitingVal && isSlotAvailable)) {
                      slotTimes.add({'slot_time': _formatSlotTimeRange(slotTimeStr)});
                    }
                  }
                }
              }

              final price = int.tryParse(slot['per_slot_amt']?.toString() ?? '0') ?? 0;
              int slotsCount = slotTimes.length;
              if (slotTimes.isEmpty && dayCategory != null) {
                final total = dayCategory.noOfSlots ?? 0;
                final available = dayCategory.availableNoOfSlots ?? 0;
                slotsCount = isWaitingVal ? (total - available) : available;
              }

              final total = price * slotsCount;
              final perSlotAmt = price;

              final discountPercent = dayCategory?.discount?.toDouble() ?? 0.0;
              final discountAmt = (total) * (discountPercent / 100.0);

              finalSlots.add({
                'is_privilege': isPrivilege,
                'court_id': courtId,
                'slot_date': dateStr,
                'slot_time': slotTimes,
                'no_slots': slotsCount,
                'per_slot_amt': perSlotAmt,
                'total_amt': total,
                'discount': discountPercent,
                'discount_amt': discountAmt,
                'no_guest_inviting': guestCount,
                'isWaiting': isWaitingVal,
                'is_waiting': isWaitingVal,
              });
            }
          }
        } catch (e) {
          debugPrint('Error re-fetching full slots provider: $e');
        }
      }
    }

    // 2. If it's single slot or multiple slots, we map directly from rawSelectedSlots
    if (finalSlots.isEmpty) {
      if (rawSlots is Map) {
        final List<Map<String, dynamic>> finalAvailable = [];
        final List<Map<String, dynamic>> finalWaiting = [];

        final rawAvailable = rawSlots['available'] as List? ?? [];
        for (final slot in rawAvailable) {
          if (slot is! Map) continue;
          final processed = _processSlotItem(slot);
          finalSlots.add(processed);

          // Build clean version for payload available array (no slot_date/slot_time)
          finalAvailable.add({
            'court_id': processed['court_id'],
            'court_no': processed['court_no'],
            'is_privilege': processed['is_privilege'],
            'no_slots': processed['no_slots'],
            'per_slot_amt': processed['per_slot_amt'],
            'total_amt': processed['total_amt'],
            'discount': processed['discount'],
            'discount_amt': processed['discount_amt'],
            'no_guest_inviting': processed['no_guest_inviting'],
            'isWaiting': processed['isWaiting'] ?? false,
            'is_waiting': processed['is_waiting'] ?? false,
          });
        }

        final rawWaiting = rawSlots['waiting'] as List? ?? [];
        for (final slot in rawWaiting) {
          if (slot is! Map) continue;
          final processed = _processSlotItem(slot);
          finalSlots.add(processed);

          // Build clean version for payload waiting array (no slot_date/slot_time)
          finalWaiting.add({
            'court_id': processed['court_id'],
            'court_no': processed['court_no'],
            'is_privilege': processed['is_privilege'],
            'no_slots': processed['no_slots'],
            'per_slot_amt': processed['per_slot_amt'],
            'total_amt': processed['total_amt'],
            'discount': processed['discount'],
            'discount_amt': processed['discount_amt'],
            'no_guest_inviting': processed['no_guest_inviting'],
            'isWaiting': processed['isWaiting'] ?? true,
            'is_waiting': processed['is_waiting'] ?? true,
          });
        }

        finalPayload['selected_slotes'] = {
          'available': finalAvailable,
          'waiting': finalWaiting,
        };
      } else {
        final List<Map<String, dynamic>> listSlots = [];
        final List<Map<String, dynamic>> waitingSlotsList = [];
        final rawList = rawSlots as List? ?? [];
        for (final slot in rawList) {
          if (slot is! Map) continue;
          final processed = _processSlotItem(slot);
          final isWaiting = processed['isWaiting'] == true || processed['is_waiting'] == true;
          if (isWaiting) {
            waitingSlotsList.add(processed);
          } else {
            listSlots.add(processed);
          }
          finalSlots.add(processed);
        }
        finalPayload['selected_slotes'] = listSlots;
        finalPayload['waiting_slotes'] = waitingSlotsList;
      }
    } else {
      // In this case (isMultipleSlot == 0 and full_day/full_week/full_month), finalSlots is populated.
      final List<Map<String, dynamic>> cleanSlots = [];
      for (final slot in rawSelectedSlots) {
        if (slot is! Map) continue;
        final courtId = int.tryParse(slot['court_id']?.toString() ?? '0') ?? 0;
        cleanSlots.add({
          'court_id': courtId,
          'is_privilege': int.tryParse(slot['is_privilege']?.toString() ?? '0') ?? 0,
          'per_slot_amt': int.tryParse(slot['per_slot_amt']?.toString() ?? '0') ?? 0,
          'no_guest_inviting':
              int.tryParse(slot['no_guest_inviting']?.toString() ?? '0') ?? 0,
        });
      }
      finalPayload['selected_slotes'] = cleanSlots;
      finalPayload.remove('waiting_slotes');
    }

    // Remove internal routing parameters
    finalPayload.remove('_requestDatesStr');
    finalPayload.remove('_requestWeeksStr');
    finalPayload.remove('_requestMonthsStr');

    final int isMultipleSlotVal =
        int.tryParse(finalPayload['is_multiple_slot']?.toString() ?? '0') ?? 0;
    if (isMultipleSlotVal == 1 ||
        (slotType != 'full_day' && slotType != 'full_week' && slotType != 'full_month')) {
      finalPayload.remove('date_ranges');
    }

    // Build coach_for_slots mapping
    final List<Map<String, dynamic>> coachForSlots = [];
    final rawCoaches = finalPayload['selected_coaches'] as List? ?? [];

    for (final slot in finalSlots) {
      final courtId = slot['court_id'];
      final dateStr = slot['slot_date'];
      var times = slot['slot_time'] as List? ?? [];
      if (times.isEmpty) {
        final startTime = finalPayload['start_time']?.toString();
        final endTime = finalPayload['end_time']?.toString();
        if (startTime != null && endTime != null) {
          times = [
            {
              'slot_time':
                  '${_formatSingleTime(startTime)}-${_formatSingleTime(endTime)}',
            },
          ];
        }
      }
      for (final t in times) {
        final timeStr = t['slot_time']?.toString();
        if (timeStr == null) continue;
        for (final coach in rawCoaches) {
          if (coach is! Map) continue;
          final coachId = int.tryParse(coach['coach_id']?.toString() ?? '0') ?? 0;
          if (coachId > 0) {
            coachForSlots.add({
              'coach_id': coachId,
              'court_id': courtId,
              'slot_date': dateStr,
              'slot_time': timeStr,
            });
          }
        }
      }
    }

    finalPayload['coach_for_slots'] = coachForSlots;

    // Build teams/players mapping
    final List<Map<String, dynamic>> finalTeamsList = [];
    final List<Map<String, dynamic>> finalPlayers = [];
    final rawPlayers = finalPayload['selected_players'] as List? ?? [];

    // 1. Build top-level players list
    for (final p in rawPlayers) {
      if (p is Map) {
        final playerId =
            int.tryParse(p['player_id']?.toString() ?? p['user_id']?.toString() ?? '0') ??
            0;
        if (playerId > 0) {
          finalPlayers.add({'user_id': playerId});
        }
      }
    }
    finalPayload['players'] = finalPlayers;

    // 2. Build teams list grouped by court_id
    if (finalSlots.isNotEmpty) {
      // Get all unique court IDs from finalSlots
      final Set<int> courtIds = {};
      for (final slot in finalSlots) {
        final courtId = int.tryParse(slot['court_id']?.toString() ?? '0') ?? 0;
        if (courtId > 0) {
          courtIds.add(courtId);
        }
      }

      for (final cid in courtIds) {
        finalTeamsList.add({
          'court_id': cid,
          'team_list': teams.map((t) => {'team': t.name, 'players': t.players}).toList(),
        });
      }
    }
    finalPayload['teams'] = finalTeamsList;

    finalPayload['is_booking_for_event'] = 0;
    finalPayload['sponsorship_data'] = [];

    return finalPayload;
  }

  FullSlotsCategoryModel? _getSelectedCategoryLocal(
    FullSlotsResponseModel response,
    String dateStr,
    int courtId,
    String slotType,
  ) {
    final fullSlotsList = response.fullSlots;
    if (fullSlotsList == null) return null;

    final courtData = fullSlotsList.firstWhere(
      (c) => c.courtId == courtId,
      orElse: () => CourtFullSlotsModel(),
    );

    final lowerSlotType = slotType.toLowerCase();
    List<FullSlotsCategoryModel>? listToSearch;
    if (lowerSlotType.contains('day')) {
      listToSearch = courtData.fullDay;
    } else if (lowerSlotType.contains('week')) {
      listToSearch = courtData.fullWeek;
    } else if (lowerSlotType.contains('month')) {
      listToSearch = courtData.fullMonth;
    }

    if (listToSearch == null) return null;

    for (final item in listToSearch) {
      if (item.date == dateStr) {
        return item;
      }
      if (item.days != null) {
        for (final day in item.days!) {
          if (day.date == dateStr) {
            return day;
          }
        }
      }
    }
    return null;
  }

  Map<String, dynamic> _processSlotItem(Map slot) {
    final courtId = int.tryParse(slot['court_id']?.toString() ?? '0') ?? 0;
    final dateStr =
        slot['slot_date']?.toString() ??
        DateFormat('yyyy-MM-dd').format(widget.selectedDate);
    final rawTimes = slot['slot_time'] as List? ?? [];
    final List<Map<String, String>> slotTimes = [];
    for (final t in rawTimes) {
      if (t is Map && t.containsKey('slot_time')) {
        slotTimes.add({'slot_time': _formatSlotTimeRange(t['slot_time'].toString())});
      } else if (t != null) {
        slotTimes.add({'slot_time': _formatSlotTimeRange(t.toString())});
      }
    }

    final price = int.tryParse(slot['per_slot_amt']?.toString() ?? '0') ?? 0;
    final finalNoSlots = int.tryParse(slot['no_slots']?.toString() ?? '1') ?? 1;
    var total = int.tryParse(slot['total_amt']?.toString() ?? '0') ?? 0;
    if (total == 0 || total == price) {
      total = price * (slotTimes.isNotEmpty ? slotTimes.length : finalNoSlots);
    }

    final discountPercent = slot['discount']?.toDouble() ?? 0.0;
    final discountAmt = slot['discount_amt']?.toDouble() ?? 0.0;
    final isWaitingVal = slot['isWaiting'] ?? slot['is_waiting'] ?? false;

    return {
      'is_privilege': int.tryParse(slot['is_privilege']?.toString() ?? '0') ?? 0,
      'court_id': courtId,
      'court_no': slot['court_no'],
      'slot_date': dateStr,
      'slot_time': slotTimes,
      'no_slots': slotTimes.isNotEmpty ? slotTimes.length : finalNoSlots,
      'per_slot_amt': price,
      'total_amt': total,
      'discount': discountPercent,
      'discount_amt': discountAmt,
      'no_guest_inviting':
          int.tryParse(slot['no_guest_inviting']?.toString() ?? '0') ?? 0,
      'isWaiting': isWaitingVal,
      'is_waiting': isWaitingVal,
    };
  }

  String _formatSlotTimeRange(String slot) {
    if (slot.contains('-')) {
      final parts = slot.split('-');
      final start = parts[0].trim();
      final end = parts[1].trim();
      return '${_formatSingleTime(start)}-${_formatSingleTime(end)}';
    }
    return _formatSingleTime(slot);
  }

  String _formatSingleTime(String time) {
    final cleaned = time.trim();
    if (RegExp(r'^\d{2}:\d{2}:\d{2}$').hasMatch(cleaned)) {
      return cleaned;
    }
    if (RegExp(r'^\d{2}:\d{2}$').hasMatch(cleaned)) {
      return '$cleaned:00';
    }
    if (cleaned.contains(':')) {
      final parts = cleaned.split(':');
      if (parts.isEmpty) return '00:00:00';
      final hour = parts[0].padLeft(2, '0');
      final minute = parts.length > 1 ? parts[1].padLeft(2, '0') : '00';
      final second = parts.length > 2 ? parts[2].padLeft(2, '0') : '00';
      return '$hour:$minute:$second';
    } else {
      final digits = cleaned.replaceAll(RegExp(r'\D'), '');
      if (digits.length == 3 || digits.length == 4) {
        final padded = digits.padLeft(4, '0');
        final hour = padded.substring(0, 2);
        final minute = padded.substring(2, 4);
        return '$hour:$minute:00';
      }
      if (digits.isNotEmpty) {
        final hour = digits.padLeft(2, '0');
        return '$hour:00:00';
      }
    }
    try {
      final format = DateFormat('HH:mm');
      final parsed = format.parse(cleaned);
      return DateFormat('HH:mm:ss').format(parsed);
    } catch (_) {}
    try {
      final format = DateFormat('h:mm a');
      final parsed = format.parse(cleaned);
      return DateFormat('HH:mm:ss').format(parsed);
    } catch (_) {}
    return cleaned;
  }

  LinearGradient _getRoleGradient(UserRole role) {
    switch (role) {
      case UserRole.club:
        return const LinearGradient(
          colors: [Color(0xFF283048), Color(0xFF859398)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.coach:
        return const LinearGradient(
          colors: [Color(0xFF232534), Color(0xFF2C3BC5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.corporate:
        return const LinearGradient(
          colors: [Color(0xFF232534), Color(0xFF414384)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.merchandiser:
        return const LinearGradient(
          colors: [Color(0xFF009A69), Color(0xFF232534)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.member:
        return const LinearGradient(
          colors: [Color(0xFF283048), Color(0xFF859398)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case UserRole.freelancer:
        return const LinearGradient(
          colors: [Color(0xFF007BFF), Color(0xFF0056CC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }
}

class Team {
  String name;
  String time;
  List<String> players;

  Team({required this.name, required this.time, required this.players});
}

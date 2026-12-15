import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/bookings/controllers/booking_controller.dart';
import 'package:smart_sports/bookings/models/full_slots_response_model.dart';
import 'package:smart_sports/bookings/widgets/booking_calendar_section.dart';
import 'package:smart_sports/bookings/widgets/customize_slot_section.dart';
import 'package:smart_sports/bookings/widgets/empty_schedule_view.dart';
import 'package:smart_sports/bookings/widgets/full_slot_section.dart';
import 'package:smart_sports/bookings/widgets/sub_widgets/booking_screen_components.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/constants/app_error_strings.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/app_bar_buttons.dart';
import 'package:smart_sports/shared/widgets/booking_step_bar.dart';
import 'package:smart_sports/shared/widgets/club_card.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/form/slot_time_picker_sheet.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';
import 'package:smart_sports/shared/widgets/selected_club_card_shimmer.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

import '../../common/models/club_item.dart';
import '../../role_specific/common/role_router.dart';
import '../../shared/navigation/role_navigation_manager.dart';
import '../models/calendar_response_model.dart';
import '../models/schedule_response_model.dart';
import '../providers/booking_provider.dart';
import '../widgets/coach_card.dart';
import 'selected_bundle_review_screen.dart';

class SelectedClubBookingScreen extends ConsumerStatefulWidget {
  final Sport selectedSport;
  final ClubItem club;
  final DateTime selectedDate;
  final RangeValues distanceRange;
  final Map<String, dynamic> bookingRequestData;
  final UserRole? role;

  const SelectedClubBookingScreen({
    super.key,
    required this.club,
    required this.selectedSport,
    required this.selectedDate,
    required this.distanceRange,
    required this.bookingRequestData,
    this.role,
  });

  @override
  ConsumerState<SelectedClubBookingScreen> createState() =>
      _SelectedClubBookingScreenState();
}

class _SelectedClubBookingScreenState
    extends ConsumerState<SelectedClubBookingScreen> {
  late final TextEditingController startDateController;
  late final TextEditingController endDateController;
  late final TextEditingController startTimeController;
  late final TextEditingController endTimeController;
  late final ScrollController weeklyScrollController;
  final ScrollController _mainScrollController = ScrollController();
  final GlobalKey _calendarKey = GlobalKey();
  final GlobalKey _fullSlotsKey = GlobalKey();

  final List<String> frequencies = [
    AppStrings.everyDay,
    AppStrings.everyWeek,
    AppStrings.everyMonth,
  ];
  final List<String> weekDays = [
    AppStrings.sunday,
    AppStrings.monday,
    AppStrings.tuesday,
    AppStrings.wednesday,
    AppStrings.thursday,
    AppStrings.friday,
    AppStrings.saturday,
  ];

  late final DateTime initialFetchDate;

  @override
  void initState() {
    super.initState();

    debugPrint('==================================================');
    debugPrint('CLUB DETAILS BROUGHT FROM ADD BOOKING SCREEN:');
    debugPrint('Club ID: ${widget.club.id}');
    debugPrint('User ID: ${widget.club.userId}');
    debugPrint('Club Name: ${widget.club.clubName}');
    debugPrint('Club Parent ID: ${widget.club.clubParentId}');
    debugPrint('No. of Users: ${widget.club.noOfUsers}');
    debugPrint('Sports Names: ${widget.club.sportsNames}');
    debugPrint('Branches Count: ${widget.club.branches}');
    debugPrint('No. of Coaches: ${widget.club.noOfCoaches}');
    debugPrint('No. of Courts: ${widget.club.noOfCourts}');
    debugPrint('Is Deleted: ${widget.club.isDeleted}');
    debugPrint('Is Favorite (raw): ${widget.club.isFavouriteRaw}');
    debugPrint('Rating Value: ${widget.club.ratingValue}');
    debugPrint('Total Reviews: ${widget.club.totalReviews}');
    debugPrint('Coach Image URLs: ${widget.club.coachImageUrls}');
    if (widget.club.address != null) {
      debugPrint(
        'Address: ${widget.club.address!.city}, ${widget.club.address!.state}, ${widget.club.address!.country}, ${widget.club.address!.zipCode}',
      );
    } else {
      debugPrint('Address: null');
    }
    debugPrint('Club Branch Image URL: ${widget.club.clubBranchImageUrl}');
    debugPrint('--------------------------------------------------');
    debugPrint('SELECTED SPORT:');
    debugPrint('Sport ID: ${widget.selectedSport.id}');
    debugPrint('Sport Name: ${widget.selectedSport.sportsName}');
    debugPrint('--------------------------------------------------');
    debugPrint('OTHER PARAMETERS:');
    debugPrint('Selected Date: ${widget.selectedDate}');
    debugPrint('Distance Range: ${widget.distanceRange}');
    debugPrint('Booking Request Data: ${widget.bookingRequestData}');
    debugPrint('==================================================');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(
            selectedClubBookingControllerProvider(widget.selectedDate).notifier,
          )
          .resetBookingState(widget.selectedDate);
      ref.invalidate(newSlotsProvider);
      ref.invalidate(fullSlotsDataProvider);
      ref.invalidate(calendarDataProvider);
    });

    initialFetchDate = DateTime.now();

    final initialDate = widget.selectedDate;
    final initialEndDate = initialDate.add(const Duration(days: 7));

    startDateController = TextEditingController(
      text:
          '${_getWeekday(initialDate.weekday)}, ${_getMonthName(initialDate.month)} ${initialDate.day}, ${initialDate.year}',
    );
    endDateController = TextEditingController(
      text:
          '${_getWeekday(initialEndDate.weekday)}, ${_getMonthName(initialEndDate.month)} ${initialEndDate.day}, ${initialEndDate.year}',
    );
    startTimeController = TextEditingController(text: '08:00 AM');
    endTimeController = TextEditingController(text: '10:30 AM');
    weeklyScrollController = ScrollController();
  }

  @override
  void dispose() {
    startDateController.dispose();
    endDateController.dispose();
    startTimeController.dispose();
    endTimeController.dispose();
    weeklyScrollController.dispose();
    _mainScrollController.dispose();
    super.dispose();
  }

  List<DateTime> _getAvailableMonthsFromFullSlots(
    List<CourtFullSlotsModel>? fullSlotsData,
  ) {
    final now = DateTime.now();
    final List<DateTime> months = [];
    for (int i = 0; i < 6; i++) {
      months.add(DateTime(now.year, now.month + i, 1));
    }
    return months;
  }

  Set<DateTime> _normalizeMonths(Iterable<DateTime> dates) {
    final monthMap = <String, DateTime>{};
    for (final date in dates) {
      final monthDate = DateTime(date.year, date.month);
      monthMap['${monthDate.year}-${monthDate.month}'] = monthDate;
    }
    return monthMap.values.toSet();
  }

  bool _isCurrentOrPastMonth(DateTime month) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);

    return !month.isAfter(currentMonth);
  }

  int get _branchId => widget.club.id;

  /// Returns a record: (canShow: bool, showUpgrade: bool)
  ///
  /// Gating rules for the Privilege Slot section:
  ///   1. If priority_booking is in subscribed_membership_plans AND
  ///      item_subscription_status == 'approved'  →  show, no upgrade button.
  ///   2. If priority_booking is in subscribed_membership_plans,
  ///      status == 'unapproved', membership_plan_service_type == 'free',
  ///      AND free trial is still active (end_date >= today) →
  ///      show WITH an upgrade button.
  ///   3. If priority_booking is NOT in subscribed_membership_plans but IS in
  ///      membership_plan_details_as_per_userrole with service_type == 'free',
  ///      AND free trial is still active →  show WITH an upgrade button.
  ///   4. Any other case (trial expired, unapproved, not offered) → hide.
  ({bool canShow, bool showUpgrade}) _getPrivilegeSlotsGating() {
    final signInResponse = ref.read(signInResponseProvider);
    if (signInResponse == null) return (canShow: false, showUpgrade: false);

    // Build a flexible slug matcher (strips role prefix for comparison)
    bool isPrivilegePlanSlug(String? slug) {
      if (slug == null) return false;
      final s = slug.trim().toLowerCase();
      if (s.contains('priority_booking')) return true;
      return false;
    }

    final allSubs =
        signInResponse.activeMembershipPlan?.subscribedMembershipPlans ??
        signInResponse.activeMembershipPlan?.subscriptionDetails ??
        [];

    // Try to find a matching subscribed plan
    SignInSubscriptionDetail? matchedSub;
    for (final sub in allSubs) {
      if (isPrivilegePlanSlug(sub.membershipNameSlug) ||
          isPrivilegePlanSlug(sub.membershipPlanSlug)) {
        matchedSub = sub;
        break;
      }
    }

    if (matchedSub != null) {
      final status =
          matchedSub.itemSubscriptionStatus?.trim().toLowerCase() ?? '';

      // Rule 1: Approved subscription → always show, no upgrade button
      if (status == 'approved') {
        return (canShow: true, showUpgrade: false);
      }

      // Rule 2: Unapproved + Free service type + active free trial → show with upgrade
      if (status == 'unapproved') {
        final serviceType =
            matchedSub.membershipPlanServiceType?.trim().toLowerCase() ??
            'paid';
        if (serviceType == 'free' && signInResponse.isFreeTrialActive) {
          return (canShow: true, showUpgrade: true);
        }
        // Unapproved + expired trial → hide
        return (canShow: false, showUpgrade: false);
      }
    }

    // Rule 3: Not in subscribed plans — check membershipPlanDetailsAsPerUserRole
    final detailsList = signInResponse.membershipPlanDetailsAsPerUserRole ?? [];
    for (final plan in detailsList) {
      if (isPrivilegePlanSlug(plan.nameSlug)) {
        final serviceType = plan.serviceType?.trim().toLowerCase() ?? 'paid';
        if (serviceType == 'free' && signInResponse.isFreeTrialActive) {
          return (canShow: true, showUpgrade: true);
        }
        // Free plan but trial expired, or paid plan not subscribed → hide
        return (canShow: false, showUpgrade: false);
      }
    }

    // Rule 4: Not found anywhere → hide
    return (canShow: false, showUpgrade: false);
  }

  void _handleNext(
    SelectedClubBookingState state,
    ScheduleModel? currentSchedule,
  ) {
    if (!state.isSelectionValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppErrorStrings.selectSlotToContinue,
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.r),
          ),
        ),
      );
      return;
    }

    final courts = currentSchedule?.courts ?? [];

    if (state.isMultipleSlot ||
        state.hasGeneralOrPrivilegeSelection ||
        state.selectedFullSlotCourts.isNotEmpty) {
      if (courts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Court data is still loading. Please try again.',
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      debugPrint('==================================================');
      debugPrint(
        '🚀 [SelectedClubBookingScreen] NAVIGATING TO SelectedBundleReviewScreen',
      );
      debugPrint(
        'Date: ${DateFormat('yyyy-MM-dd').format(state.selectedDate)}',
      );
      debugPrint(
        'Selected General Bundles (1-Hour): ${state.selectedGeneralBundles.entries.where((e) => e.value).map((e) => e.key).toList()}',
      );
      debugPrint(
        'Selected General Single Slots (30-Min): ${state.selectedGeneralSlots.entries.where((e) => e.value).map((e) => e.key).toList()}',
      );
      debugPrint(
        'Selected Privilege Bundles (1-Hour): ${state.selectedPrivilegeBundles.entries.where((e) => e.value).map((e) => e.key).toList()}',
      );
      debugPrint(
        'Selected Privilege Single Slots (30-Min): ${state.selectedPrivilegeSlots.entries.where((e) => e.value).map((e) => e.key).toList()}',
      );
      debugPrint('Booking Request Data: ${_buildBookingRequestData(state)}');
      debugPrint('==================================================');

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => SelectedBundleReviewScreen(
            selectedDate: widget.selectedDate,
            club: widget.club,
            selectedSport: widget.selectedSport,
            courts: courts,
            bookingRequestData: _buildBookingRequestData(state),
            role: widget.role,
          ),
        ),
      );
      return;
    }

    // if (state.isMultipleSlot) {
    //   final Map<int, String> courtNames = {};
    //   if (state.slotsResponse?.schedules != null) {
    //     for (var s in state.slotsResponse?.schedules ?? []) {
    //       for (var c in s.courts) {
    //         courtNames[c.id] = 'Court ${c.courtName ?? c.courtNo}';
    //       }
    //     }
    //   }
    //
    //   final List<SlotAmountModel> availableSlots = [];
    //   final List<SlotAmountModel> waitingSlots = [];
    //
    //   if (state.slotsResponse != null) {
    //     // Extract general available/waiting
    //     for (var group in state.slotsResponse?.general?.available ?? []) {
    //       for (var slot in group.slots) {
    //         final key = "general_available_${slot.courtId}_${slot.perSlotAmt}";
    //         if (state.selectedSummarySlots.contains(key)) {
    //           availableSlots.add(slot);
    //         }
    //       }
    //     }
    //     for (var group in state.slotsResponse?.general?.waiting ?? []) {
    //       for (var slot in group.slots) {
    //         final key = "general_waiting_${slot.courtId}_${slot.perSlotAmt}";
    //         if (state.selectedSummarySlots.contains(key)) {
    //           waitingSlots.add(slot);
    //         }
    //       }
    //     }
    //     // Extract privilege available/waiting
    //     for (var group in state.slotsResponse?.privilege?.available ?? []) {
    //       for (var slot in group.slots) {
    //         final key = "privilege_available_${slot.courtId}_${slot.perSlotAmt}";
    //         if (state.selectedSummarySlots.contains(key)) {
    //           availableSlots.add(slot);
    //         }
    //       }
    //     }
    //     for (var group in state.slotsResponse?.privilege?.waiting ?? []) {
    //       for (var slot in group.slots) {
    //         final key = "privilege_waiting_${slot.courtId}_${slot.perSlotAmt}";
    //         if (state.selectedSummarySlots.contains(key)) {
    //           waitingSlots.add(slot);
    //         }
    //       }
    //     }
    //   }
    //
    //   final schedules = state.slotsResponse?.schedules ?? [];
    //
    //   final schedule = schedules.isEmpty
    //       ? null
    //       : schedules.firstWhere(
    //           (s) => s.branchId == 170 && s.sportId == widget.selectedSport.id,
    //           orElse: () => schedules.first,
    //         );
    //
    //   final courts = schedule?.courts ?? [];
    //
    //   Navigator.of(context).push(
    //     MaterialPageRoute(
    //       builder: (context) => SelectedBundleReviewScreen(
    //         selectedDate: state.selectedDate,
    //         club: widget.club,
    //         selectedSport: widget.selectedSport,
    //         courts: courts,
    //         role: widget.role,
    //       ),
    //     ),
    //   );
    // } else {
    //   if (state.hasGeneralOrPrivilegeSelection ||
    //       state.selectedFullSlotCourts.isNotEmpty) {
    //     final formattedDate = DateFormat('yyyy-MM-dd').format(state.selectedDate);
    //     final slotsAsync = ref.read(
    //       newSlotsProvider((
    //         sportId: widget.selectedSport.id,
    //         branchId: 170,
    //         date: formattedDate,
    //         isMultipleRepeatedSlot: 0,
    //         days: null,
    //         startDate: null,
    //         endDate: null,
    //         startTime: null,
    //         endTime: null,
    //       )),
    //     );
    //     final schedules = slotsAsync.asData?.value.schedules ?? [];
    //     final schedule = schedules.isEmpty
    //         ? null
    //         : schedules.firstWhere(
    //             (s) => s.branchId == 170 && s.sportId == widget.selectedSport.id,
    //             orElse: () => schedules.first,
    //           );
    //
    //     Navigator.of(context).push(
    //       MaterialPageRoute(
    //         builder: (context) => SelectedBundleReviewScreen(
    //           selectedDate: state.selectedDate,
    //           club: widget.club,
    //           selectedSport: widget.selectedSport,
    //           courts: courts,
    //           role: widget.role,
    //         ),
    //       ),
    //     );
    //     return;
    //   }
    // }
  }

  String _getWeekday(int weekday) {
    switch (weekday) {
      case 1:
        return AppStrings.monday;
      case 2:
        return AppStrings.tuesday;
      case 3:
        return AppStrings.wednesday;
      case 4:
        return AppStrings.thursday;
      case 5:
        return AppStrings.friday;
      case 6:
        return AppStrings.saturday;
      case 7:
        return AppStrings.sunday;
      default:
        return '';
    }
  }

  Map<String, dynamic> _buildBookingRequestData(
    SelectedClubBookingState state,
  ) {
    final payload = Map<String, dynamic>.from(widget.bookingRequestData);
    final isMultipleSlot = state.isMultipleSlot ? 1 : 0;

    payload['is_multiple_slot'] = isMultipleSlot;

    if (!state.isMultipleSlot) {
      payload.remove('slot_type');
      payload.remove('days');
      payload.remove('start_date');
      payload.remove('end_date');
      payload.remove('start_time');
      payload.remove('end_time');
      payload.remove('selected_slotes');
      payload.remove('month_type');
      payload.remove('fixed_dates');
      payload.remove('fixed_weeks');
      return payload;
    }

    final String frequency = state.selectedFrequency.trim().toLowerCase();
    if (frequency == 'every day' || frequency == 'everyday') {
      payload['slot_type'] = 'everyday';
    } else if (frequency == 'every week' || frequency == 'everyweek') {
      payload['slot_type'] = 'every week';
    } else if (frequency == 'every month' || frequency == 'everymonth') {
      payload['slot_type'] = 'every month';
    } else {
      payload['slot_type'] = frequency;
    }

    payload['days'] = _getPayloadDays(state);
    DateTime resolvedStartDate = state.startDate ?? state.selectedDate;
    DateTime resolvedEndDate =
        state.endDate ?? state.selectedDate.add(const Duration(days: 7));

    if (payload['slot_type'] == 'every month') {
      if (state.selectedStartMonth.isNotEmpty) {
        try {
          resolvedStartDate = DateFormat(
            'MMMM, yyyy',
          ).parse(state.selectedStartMonth);
        } catch (_) {}
      }
      if (state.selectedEndMonth.isNotEmpty) {
        try {
          final endParsed = DateFormat(
            'MMMM, yyyy',
          ).parse(state.selectedEndMonth);
          resolvedEndDate = DateTime(
            endParsed.year,
            endParsed.month + 1,
            0,
          ); // Last day of month
        } catch (_) {}
      }
      payload['start_date'] = DateFormat('yyyy-MM').format(resolvedStartDate);
      payload['end_date'] = DateFormat('yyyy-MM').format(resolvedEndDate);
    } else {
      payload['start_date'] = DateFormat(
        'yyyy-MM-dd',
      ).format(resolvedStartDate);
      payload['end_date'] = DateFormat('yyyy-MM-dd').format(resolvedEndDate);
    }
    final resolvedStartTime =
        state.startTime ?? const TimeOfDay(hour: 8, minute: 0);
    final resolvedEndTime =
        state.endTime ?? const TimeOfDay(hour: 10, minute: 30);
    payload['start_time'] = '${_formatTimeForApi(resolvedStartTime)}:00';
    payload['end_time'] = '${_formatTimeForApi(resolvedEndTime)}:00';

    if (payload['slot_type'] == 'every month') {
      payload['month_type'] = state.isFixedDates
          ? 'fixed_dates'
          : 'fixed_days_of_weeks';
      if (state.isFixedDates) {
        payload['fixed_dates'] = state.selectedMonthlyDates
            .map((date) => DateFormat('yyyy-MM-dd').format(date))
            .toList();
        payload.remove('fixed_weeks');
      } else if (state.isFixedDaysOfWeeks) {
        final dayNames = [
          'sunday',
          'monday',
          'tuesday',
          'wednesday',
          'thursday',
          'friday',
          'saturday',
        ];
        final Map<String, List<String>> fixedWeeks = {};
        for (
          int weekIdx = 0;
          weekIdx < state.monthlyWeekDaysList.length;
          weekIdx++
        ) {
          final List<String> daysInWeek = [];
          final week = state.monthlyWeekDaysList[weekIdx];
          for (int dayIdx = 0; dayIdx < week.length; dayIdx++) {
            if (week[dayIdx]) {
              daysInWeek.add(dayNames[dayIdx]);
            }
          }
          if (daysInWeek.isNotEmpty) {
            fixedWeeks[(weekIdx + 1).toString()] = daysInWeek;
          }
        }
        payload['fixed_weeks'] = fixedWeeks;
        payload.remove('fixed_dates');
      }
    } else {
      payload.remove('month_type');
      payload.remove('fixed_dates');
      payload.remove('fixed_weeks');
    }

    if (payload.containsKey('user_id') && payload['user_id'] != null) {
      payload['user_id'] =
          int.tryParse(payload['user_id'].toString()) ?? payload['user_id'];
    }
    if (payload.containsKey('sport_id') && payload['sport_id'] != null) {
      payload['sport_id'] =
          int.tryParse(payload['sport_id'].toString()) ?? payload['sport_id'];
    }
    payload['branch_id'] = _branchId;

    return payload;
  }

  List<String> _getPayloadDays(SelectedClubBookingState state) {
    if (state.repeatType == RepeatType.daily) {
      return weekDays.map((day) => day.toLowerCase()).toList();
    }

    if (state.repeatType == RepeatType.weekly) {
      return _getSelectedDaysList(
        state,
      ).map((day) => day.toLowerCase()).toList();
    }

    if (state.isFixedDaysOfWeeks) {
      return _getSelectedMonthlyWeekDays(
        state,
      ).map((day) => day.toLowerCase()).toList();
    }

    return _getDaysFromMonthlyDates(
      state,
    ).map((day) => day.toLowerCase()).toList();
  }

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }

  void _scrollToCalendar() {
    final context = _calendarKey.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    }
  }

  void _scrollToFullSlots() {
    final context = _fullSlotsKey.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    }
  }

  void _onFullSlotsCalendarTap(
    SelectedClubBookingController controller, {
    bool isMultiSelect = false,
    bool isWeekSelect = false,
    bool isMonthSelect = false,
  }) {
    final state = ref.read(
      selectedClubBookingControllerProvider(widget.selectedDate),
    );
    final isSameModeActive =
        (isMonthSelect && state.isFullSlotsMonthSelectMode) ||
        (isWeekSelect && state.isFullSlotsWeekSelectMode) ||
        (isMultiSelect && state.isFullSlotsMultiSelectMode);

    if (isSameModeActive) {
      controller.updateScrolledFromFullSlots(false);
      if (isMonthSelect) {
        controller.updateFullSlotsMonthSelectMode(false);
      } else if (isWeekSelect) {
        controller.updateFullSlotsWeekSelectMode(false);
      } else {
        controller.updateFullSlotsMultiSelectMode(false);
      }
      controller.clearAppliedFullSlotsMode();
      return;
    }

    controller.clearFullSlotsSelection();
    controller.updateScrolledFromFullSlots(true);
    if (isWeekSelect) {
      controller.updateFullSlotsWeekSelectMode(true);
    } else if (isMonthSelect) {
      controller.updateFullSlotsMonthSelectMode(true);
    } else {
      controller.updateFullSlotsMultiSelectMode(isMultiSelect);
    }
    _scrollToCalendar();
  }

  Set<DateTime> _getSundayToSaturdayWeek(DateTime selectedDate) {
    final normalizedDate = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );

    // DateTime.weekday: Monday = 1, Sunday = 7
    // We need Sunday = 0, Monday = 1, ..., Saturday = 6
    final int daysFromSunday = normalizedDate.weekday % 7;

    final DateTime weekStart = normalizedDate.subtract(
      Duration(days: daysFromSunday),
    );

    return List.generate(7, (index) {
      final date = weekStart.add(Duration(days: index));
      return DateTime(date.year, date.month, date.day);
    }).toSet();
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _toggleFullWeekSelection(
    DateTime selectedDate,
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
  ) {
    // ── Validation: only future weeks are selectable ─────────────────────────
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    // Sun=0, Mon=1, …, Sat=6 (same convention as _getSundayToSaturdayWeek)
    final int todayOffset = today.weekday % 7;
    final DateTime currentWeekSunday = today.subtract(
      Duration(days: todayOffset),
    );

    final int selectedOffset = selectedDate.weekday % 7;
    final DateTime selectedWeekSunday = selectedDate.subtract(
      Duration(days: selectedOffset),
    );

    if (!selectedWeekSunday.isAfter(currentWeekSunday)) {
      _showInvalidWeekDialog(
        context,
        'Please select a future week.\nCurrent and past weeks cannot be booked as Full Week.',
      );
      return;
    }

    // ── Update calendar highlight (toggle the chosen week) ───────────────────
    final weekDates = _getSundayToSaturdayWeek(selectedDate);
    final newDates = Set<DateTime>.from(state.selectedMonthlyDates);
    final bool isAlreadySelected = newDates.contains(weekDates.first);

    if (isAlreadySelected) {
      newDates.removeAll(weekDates);
    } else {
      newDates.addAll(weekDates);
    }
    controller.setSelectedMonthlyDates(newDates);

    // Calculate unique week numbers for all selected weeks
    final uniqueWeeks = newDates
        .map((date) {
          final sunOffset = date.weekday % 7;
          final sun = date.subtract(Duration(days: sunOffset));
          final wed = sun.add(const Duration(days: 3));
          final dayOfYear = wed.difference(DateTime(wed.year, 1, 1)).inDays + 1;
          return ((dayOfYear - wed.weekday + 10) / 7).floor();
        })
        .toSet()
        .toList();

    uniqueWeeks.sort();
    final tempWeeksStr = uniqueWeeks.isEmpty ? null : uniqueWeeks.join(',');

    // Calculate unique months of the Sundays of the selected weeks
    final uniqueMonths = newDates
        .map((date) {
          final sunOffset = date.weekday % 7;
          final sun = date.subtract(Duration(days: sunOffset));
          return DateFormat('yyyy-MM').format(sun);
        })
        .toSet()
        .toList();

    uniqueMonths.sort();
    final tempMonthsStr = uniqueMonths.isEmpty ? null : uniqueMonths.join(',');

    // Store as temp so the user can still cancel before pressing Apply.
    controller.updateTempSelectedFullSlotsWeekNo(tempWeeksStr);
    controller.updateSelectedFullSlotsMonth(tempMonthsStr);
  }

  void _showInvalidWeekDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.4),
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24.r),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24.r),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1A6FE8).withOpacity(0.15),
                blurRadius: 30,
                spreadRadius: 0,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon header
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(vertical: 24.h),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFF3F3), Color(0xFFFFE8E8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24.r),
                    topRight: Radius.circular(24.r),
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 56.w,
                    height: 56.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF4D4D).withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.event_busy_rounded,
                      color: const Color(0xFFFF4D4D),
                      size: 28.sp,
                    ),
                  ),
                ),
              ),
              // Body
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 20.h, 24.w, 24.h),
                child: Column(
                  children: [
                    Text(
                      'Invalid Week Selection',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700,
                        fontSize: 17.sp,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      message,
                      style: GoogleFonts.poppins(
                        fontSize: 13.sp,
                        color: Colors.grey.shade600,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 24.h),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1A6FE8),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: EdgeInsets.symmetric(vertical: 13.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(
                          'Got it',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 14.sp,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(
      selectedClubBookingControllerProvider(widget.selectedDate),
    );
    final controller = ref.read(
      selectedClubBookingControllerProvider(widget.selectedDate).notifier,
    );

    final formattedDate = DateFormat('yyyy-MM-dd').format(state.selectedDate);
    final initialCalendarFormattedDate = DateFormat(
      'yyyy-MM-dd',
    ).format(initialFetchDate);

    final apiAction = state.pageMonth == 0
        ? 'prev'
        : (state.calendarAction == 'prev' ? 'prev' : 'next');
    final apiPageMonth = state.pageMonth == 0
        ? 0
        : (state.calendarAction == 'prev'
              ? state.pageMonth
              : state.pageMonth - 1);

    // Single slot (Calendar mode) — params include action & pageMonth so Riverpod
    // re-fetches automatically whenever the user taps next/prev month.
    final calendarDataAsync = state.isSingleSlot
        ? ref.watch(
            calendarDataProvider((
              sportId: widget.selectedSport.id,
              branchId: _branchId,
              date: initialCalendarFormattedDate,
              action: apiAction,
              pageMonth: apiPageMonth,
            )),
          )
        : null;

    if (state.isSingleSlot && calendarDataAsync != null) {
      ref.listen(
        calendarDataProvider((
          sportId: widget.selectedSport.id,
          branchId: _branchId,
          date: initialCalendarFormattedDate,
          action: apiAction,
          pageMonth: apiPageMonth,
        )),
        (previous, next) {
          if (next.hasValue) {
            controller.updateApiCalendar(
              next.value?.calendar,
              pagination: next.value?.pagination,
            );
          }
        },
      );
    }

    final slotsResponseAsync = ref.watch(
      newSlotsProvider((
        sportId: widget.selectedSport.id,
        branchId: _branchId,
        date: formattedDate,
        isMultipleRepeatedSlot: 0,
        days: null,
        startDate: null,
        endDate: null,
        startTime: null,
        endTime: null,
        type: null,
        monthType: null,
        fixedDates: null,
        fixedWeeks: null,
      )),
    );

    // ── Full-slots API params ─────────────────────────────────────────────────
    // `requestWeeksStr` comes from the controller state so Riverpod re-fetches
    // whenever the user applies a new week selection.
    // `requestMonthsStr` follows the same pattern: when the user has applied a
    // week / month selection we preserve their choice; otherwise we default to
    // the calendar's selected date.
    final fsDate = state.selectedDate;

    final String requestDatesStr;
    if (state.selectedFullSlotsDates != null) {
      requestDatesStr = state.selectedFullSlotsDates!;
    } else {
      requestDatesStr = DateFormat('yyyy-MM-dd').format(fsDate);
    }
    // Use the persisted week number (initialised from today's date, updated
    // when the user taps "Apply Selection" after picking a week).
    final requestWeeksStr = state.selectedFullSlotsWeekNo.toString();

    final String requestMonthsStr;
    if (state.isFullSlotsMonthSelectMode &&
        state.selectedMonthlyDates.isNotEmpty) {
      requestMonthsStr = state.selectedMonthlyDates
          .map((d) => DateFormat('yyyy-MM').format(d))
          .join(',');
    } else if (state.selectedFullSlotsMonth != null) {
      // Preserve the month that was active when the last week/date was applied.
      requestMonthsStr = state.selectedFullSlotsMonth!;
    } else {
      requestMonthsStr = DateFormat('yyyy-MM').format(fsDate);
    }

    final fullSlotsResponseAsync = state.isSingleSlot
        ? ref.watch(
            fullSlotsDataProvider((
              sportId: widget.selectedSport.id,
              branchId: _branchId,
              dates: requestDatesStr,
              weeks: requestWeeksStr,
              months: requestMonthsStr,
            )),
          )
        : null;

    final schedules =
        slotsResponseAsync.asData?.value.schedules ??
        state.slotsResponse?.schedules ??
        [];
    final schedule = schedules.isEmpty
        ? null
        : schedules.firstWhere(
            (s) =>
                s.branchId == _branchId && s.sportId == widget.selectedSport.id,
            orElse: () => schedules.first,
          );

    return Scaffold(
      backgroundColor: const Color(0xFFEFF6FF),
      appBar: CustomAppBar(
        title: "Add Booking",
        backgroundColor: const Color(0xFFEFF6FF),
        role: widget.role,
        onBackTap: () {
          ref.invalidate(
            selectedClubBookingControllerProvider(widget.selectedDate),
          );
          Navigator.of(context).pop();
        },
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              controller: _mainScrollController,
              slivers: [
                SliverToBoxAdapter(
                  child: _buildBody(
                    state,
                    controller,
                    calendarDataAsync,
                    slotsResponseAsync,
                    fullSlotsResponseAsync,
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: AppTheme.appBarBackground,
            child: BookingStepBar(
              role: widget.role,
              isNextActive: state.isSelectionValid,
              onCancel: () {
                ref.invalidate(
                  selectedClubBookingControllerProvider(widget.selectedDate),
                );
                Navigator.of(context).pop();
              },
              onPrevious: () {
                ref.invalidate(
                  selectedClubBookingControllerProvider(widget.selectedDate),
                );
                Navigator.of(context).pop();
              },
              onNext: () => _handleNext(state, schedule),
              showPrevious: false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
    AsyncValue<CalendarResponseModel>? calendarDataAsync,
    AsyncValue<ScheduleResponseModel>? slotsResponseAsync,
    AsyncValue<FullSlotsResponseModel>? fullSlotsResponseAsync,
  ) {
    if (state.isSingleSlot) {
      final slotsData = slotsResponseAsync?.asData?.value;

      // Dynamically merge the current month's fetched data with the state calendar
      final List<dynamic>? currentCalendar =
          calendarDataAsync?.asData?.value.calendar;
      final List<dynamic>? resolvedCalendar;
      if (currentCalendar == null) {
        resolvedCalendar = state.apiCalendar;
      } else if (state.apiCalendar == null) {
        resolvedCalendar = currentCalendar;
      } else {
        final Map<String, dynamic> mergedMap = {};
        for (var item in state.apiCalendar!) {
          final dateStr = item is Map ? item['date'] : item.date;
          if (dateStr != null) mergedMap[dateStr] = item;
        }
        for (var item in currentCalendar) {
          final dateStr = item is Map ? item['date'] : item.date;
          if (dateStr != null) mergedMap[dateStr] = item;
        }
        resolvedCalendar = mergedMap.values.toList();
      }

      if (calendarDataAsync != null &&
          calendarDataAsync.isLoading &&
          resolvedCalendar == null) {
        return _buildShimmerLoading();
      }

      return _buildContent(
        state,
        controller,
        resolvedCalendar,
        slotsResponseAsync,
        fullSlotsResponseAsync,
        slotsData,
        isCalendarLoading: calendarDataAsync?.isLoading ?? false,
      );
    } else {
      return _buildContent(
        state,
        controller,
        null,
        slotsResponseAsync,
        null,
        state.slotsResponse,
      );
    }
  }

  Widget _buildContent(
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
    List<dynamic>? apiCalendar,
    AsyncValue<ScheduleResponseModel>? slotsResponseAsync,
    AsyncValue<FullSlotsResponseModel>? fullSlotsResponseAsync,
    ScheduleResponseModel? multipleSlotsResponse, {
    bool isCalendarLoading = false,
  }) {
    final schedules =
        slotsResponseAsync?.asData?.value.schedules ??
        multipleSlotsResponse?.schedules ??
        [];
    final schedule = schedules.isEmpty
        ? null
        : schedules.firstWhere(
            (s) =>
                s.branchId == _branchId && s.sportId == widget.selectedSport.id,
            orElse: () => schedules.first,
          );
    final courts = schedule?.courts ?? [];

    void showInvalidMonthDialog(String message) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            'Invalid Month',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          content: Text(message, style: GoogleFonts.poppins()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Okay', style: GoogleFonts.poppins()),
            ),
          ],
        ),
      );
    }

    void showFullSlotMonthDialog(List<CourtFullSlotsModel>? fullSlotsData) {
      final months = _getAvailableMonthsFromFullSlots(fullSlotsData);

      if (months.isEmpty) {
        showInvalidMonthDialog('No valid months available for selection.');
        return;
      }

      final controller = ref.read(
        selectedClubBookingControllerProvider(widget.selectedDate).notifier,
      );
      final state = ref.read(
        selectedClubBookingControllerProvider(widget.selectedDate),
      );
      final Set<DateTime> tempSelectedMonths = {
        ..._normalizeMonths(state.selectedMonthlyDates).where(
          (selectedMonth) => months.any(
            (availableMonth) =>
                availableMonth.year == selectedMonth.year &&
                availableMonth.month == selectedMonth.month &&
                !_isCurrentOrPastMonth(availableMonth),
          ),
        ),
      };

      showDialog(
        context: context,
        barrierColor: Colors.black.withOpacity(0.35),
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return Dialog(
                insetPadding: EdgeInsets.symmetric(horizontal: 16.w),
                backgroundColor: Colors.transparent,
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(16.w, 18.h, 16.w, 16.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(18.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select Months',
                        style: GoogleFonts.poppins(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1F1F1F),
                        ),
                      ),
                      SizedBox(height: 16.h),

                      SizedBox(
                        height: 160.h,
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const BouncingScrollPhysics(),
                          itemCount: months.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 10.w,
                                mainAxisSpacing: 10.h,
                                mainAxisExtent: 42.h,
                              ),
                          itemBuilder: (context, index) {
                            final month = months[index];

                            final isDisabled = _isCurrentOrPastMonth(month);

                            final isSelected = tempSelectedMonths.any(
                              (m) =>
                                  m.year == month.year &&
                                  m.month == month.month,
                            );

                            return InkWell(
                              borderRadius: BorderRadius.circular(4.r),
                              onTap: isDisabled
                                  ? null
                                  : () {
                                      setDialogState(() {
                                        if (isSelected) {
                                          tempSelectedMonths.removeWhere(
                                            (m) =>
                                                m.year == month.year &&
                                                m.month == month.month,
                                          );
                                        } else {
                                          tempSelectedMonths.add(month);
                                        }
                                      });
                                    },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: EdgeInsets.symmetric(horizontal: 8.w),
                                decoration: BoxDecoration(
                                  color: isDisabled
                                      ? const Color(0xFFF1F3F5)
                                      : isSelected
                                      ? const Color(0xFFEAF4FF)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(8.r),
                                  border: Border.all(
                                    color: isDisabled
                                        ? const Color(0xFFE2E8F0)
                                        : isSelected
                                        ? const Color(0xFF2196F3)
                                        : Colors.grey.shade300,
                                    width: 1.2.w,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 16.w,
                                      height: 16.w,
                                      child: Checkbox(
                                        value: isSelected,
                                        onChanged: isDisabled
                                            ? null
                                            : (_) {
                                                setDialogState(() {
                                                  if (isSelected) {
                                                    tempSelectedMonths
                                                        .removeWhere(
                                                          (m) =>
                                                              m.year ==
                                                                  month.year &&
                                                              m.month ==
                                                                  month.month,
                                                        );
                                                  } else {
                                                    tempSelectedMonths.add(
                                                      month,
                                                    );
                                                  }
                                                });
                                              },
                                        activeColor: const Color(0xFF2196F3),
                                        side: BorderSide(
                                          color: isDisabled
                                              ? Colors.grey.shade400
                                              : const Color(0xFF2A2A2A),
                                          width: 1.5,
                                        ),
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ),
                                    SizedBox(width: 8.w),
                                    Expanded(
                                      child: Text(
                                        DateFormat('MMMM yyyy').format(month),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11.sp,
                                          fontWeight: FontWeight.w600,
                                          color: isDisabled
                                              ? const Color(0xFF8A94A6)
                                              : const Color(0xFF1F1F1F),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      // ConstrainedBox(
                      //   constraints: BoxConstraints(maxHeight: 260.h),
                      //   child: SingleChildScrollView(
                      //     child: Wrap(
                      //       spacing: 8.w,
                      //       runSpacing: 10.h,
                      //       children: months.map((month) {
                      //         final isDisabled = _isCurrentOrPastMonth(month);
                      //         final isSelected = tempSelectedMonths.any(
                      //           (m) => m.year == month.year && m.month == month.month,
                      //         );
                      //
                      //         return InkWell(
                      //           borderRadius: BorderRadius.circular(8.r),
                      //           onTap: isDisabled
                      //               ? null
                      //               : () {
                      //                   setDialogState(() {
                      //                     if (isSelected) {
                      //                       tempSelectedMonths.removeWhere(
                      //                         (m) =>
                      //                             m.year == month.year &&
                      //                             m.month == month.month,
                      //                       );
                      //                     } else {
                      //                       tempSelectedMonths.add(month);
                      //                     }
                      //                   });
                      //                 },
                      //           child: AnimatedContainer(
                      //             duration: const Duration(milliseconds: 180),
                      //             padding: EdgeInsets.symmetric(
                      //               horizontal: 10.w,
                      //               vertical: 7.h,
                      //             ),
                      //             decoration: BoxDecoration(
                      //               color: isDisabled
                      //                   ? const Color(0xFFF7E7EA)
                      //                   : isSelected
                      //                   ? const Color(0xFFEAF4FF)
                      //                   : Colors.white,
                      //               borderRadius: BorderRadius.circular(8.r),
                      //               border: Border.all(
                      //                 color: isDisabled
                      //                     ? Colors.grey.shade300
                      //                     : isSelected
                      //                     ? const Color(0xFF2196F3)
                      //                     : Colors.grey.shade300,
                      //                 width: 1.2.w,
                      //               ),
                      //             ),
                      //             child: Row(
                      //               mainAxisSize: MainAxisSize.min,
                      //               children: [
                      //                 SizedBox(
                      //                   width: 18.w,
                      //                   height: 18.w,
                      //                   child: Checkbox(
                      //                     value: isSelected,
                      //                     onChanged: isDisabled
                      //                         ? null
                      //                         : (_) {
                      //                             setDialogState(() {
                      //                               if (isSelected) {
                      //                                 tempSelectedMonths.removeWhere(
                      //                                   (m) =>
                      //                                       m.year == month.year &&
                      //                                       m.month == month.month,
                      //                                 );
                      //                               } else {
                      //                                 tempSelectedMonths.add(month);
                      //                               }
                      //                             });
                      //                           },
                      //                     activeColor: const Color(0xFF2196F3),
                      //                     side: BorderSide(
                      //                       color: isDisabled
                      //                           ? Colors.grey.shade400
                      //                           : Colors.grey.shade500,
                      //                       width: 1.2,
                      //                     ),
                      //                     materialTapTargetSize:
                      //                         MaterialTapTargetSize.shrinkWrap,
                      //                     visualDensity: VisualDensity.compact,
                      //                   ),
                      //                 ),
                      //                 SizedBox(width: 6.w),
                      //                 Text(
                      //                   DateFormat('MMMM yyyy').format(month),
                      //                   style: GoogleFonts.poppins(
                      //                     fontSize: 13.sp,
                      //                     fontWeight: FontWeight.w600,
                      //                     color: isDisabled
                      //                         ? Colors.grey.shade400
                      //                         : const Color(0xFF1F1F1F),
                      //                   ),
                      //                 ),
                      //               ],
                      //             ),
                      //           ),
                      //         );
                      //       }).toList(),
                      //     ),
                      //   ),
                      // ),
                      SizedBox(height: 24.h),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppBarButtons(
                            text: 'Cancel',
                            isActive: true,
                            isDanger: true,
                            width: 95.w,
                            height: 38.h,
                            onTap: () => Navigator.pop(dialogContext),
                          ),
                          SizedBox(width: 14.w),
                          AppBarButtons(
                            text: 'Okay',
                            isActive: true,
                            width: 95.w,
                            height: 38.h,
                            onTap: () {
                              if (tempSelectedMonths.isEmpty) {
                                showInvalidMonthDialog(
                                  'Invalid Month selected. Please select valid month.',
                                );
                                return;
                              }

                              debugPrint(
                                'SELECTED MONTHS => ${tempSelectedMonths.map((e) => DateFormat('MMMM yyyy').format(e)).toList()}',
                              );

                              final monthStr = tempSelectedMonths
                                  .map((d) => DateFormat('yyyy-MM').format(d))
                                  .join(',');
                              controller.updateSelectedFullSlotsMonth(
                                monthStr,
                              );
                              controller.setSelectedMonthlyDates(
                                tempSelectedMonths,
                              );

                              // Commit the applied mode so non-month cards stay
                              // disabled even after the calendar mode is turned off.
                              controller.setAppliedFullSlotsMode('month');

                              // Trigger a fresh API fetch with the selected months.
                              final curState = ref.read(
                                selectedClubBookingControllerProvider(
                                  widget.selectedDate,
                                ),
                              );
                              final datesStr = DateFormat(
                                'yyyy-MM-dd',
                              ).format(curState.selectedDate);
                              ref.invalidate(
                                fullSlotsDataProvider((
                                  sportId: widget.selectedSport.id,
                                  branchId: _branchId,
                                  dates: datesStr,
                                  weeks: curState.selectedFullSlotsWeekNo,
                                  months: monthStr,
                                )),
                              );
                              ref.invalidate(fullSlotsDataProvider);

                              // Dismiss the calendar picker but keep appliedFullSlotsMode.
                              controller.updateFullSlotsMonthSelectMode(
                                false,
                              );

                              Navigator.pop(dialogContext);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ).then((_) {
        controller.updateFullSlotsMonthSelectMode(false);
      });
    }

    final favState = ref.watch(clubFavouriteProvider(widget.club.id));
    final isFavorite = favState.value ?? widget.club.isFavorite;

    return Padding(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 16.h, left: 14.w, right: 14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: Text(
                    'Selected Club',
                    style: GoogleFonts.poppins(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF5A5A5A),
                    ),
                  ),
                ),
                ClubCard(
                  clubItem: widget.club,
                  branches: widget.club.branches,
                  courts: widget.club.courts,
                  statusText: widget.club.displayStatus,
                  isSelected: false,
                  isFavorite: isFavorite,
                  onFavoriteToggle: () async {
                    AppLoader.show(context);
                    try {
                      final messenger = ScaffoldMessenger.of(context);
                      final response = await ref
                          .read(clubFavouriteProvider(widget.club.id).notifier)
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
                  },
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          Container(
            margin: EdgeInsets.symmetric(horizontal: 14.0.w),
            padding: EdgeInsets.only(bottom: 6.h),
            decoration: BoxDecoration(
              gradient: AppTheme.collapseArrowGradient,
              border: Border.all(color: Colors.white, width: 1.w),
              borderRadius: BorderRadius.circular(12.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  spreadRadius: 1,
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                (() {
                  return CustomizeSlotsSection(
                    isSingleSlot: state.isSingleSlot,
                    isMultipleSlot: state.isMultipleSlot,
                    showCustomizeSlots: state.showCustomizeSlots,
                    onSingleSlotTap: controller.toggleSingleSlot,
                    onMultipleSlotTap: controller.toggleMultipleSlot,
                    customizeSlotsForm: _buildCustomizeSlotsForm(
                      state,
                      controller,
                      courts,
                    ),
                    summaryWidget: null,
                  );
                })(),
                if (state.isSingleSlot) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.selectDateForBooking,
                          style: GoogleFonts.poppins(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        BookingCalendarSection(
                          key: _calendarKey,
                          currentDate: state.currentDate,
                          selectedDate: state.selectedDate,
                          selectedDates:
                              (state.isFullSlotsMultiSelectMode ||
                                  state.isFullSlotsWeekSelectMode ||
                                  state.isFullSlotsMonthSelectMode ||
                                  state.selectedFullSlotCourts.isNotEmpty ||
                                  state.appliedFullSlotsMode != 'none')
                              ? state.selectedMonthlyDates
                              : null,
                          apiCalendar: apiCalendar,
                          pageMonth: state.pageMonth,
                          isLoading: isCalendarLoading,
                          onPreviousMonth: () => controller.goToPrevMonth(),
                          onNextMonth: () => controller.goToNextMonth(),
                          onDateSelected: (date) {
                            if (state.isFullSlotsMultiSelectMode) {
                              controller.toggleMonthlyDate(date);
                            } else if (state.isFullSlotsWeekSelectMode) {
                              _toggleFullWeekSelection(date, state, controller);
                            } else if (state.isFullSlotsMonthSelectMode) {
                              controller.toggleFullSlotsMonth(date);
                            } else {
                              controller.updateSelectedDate(date);
                              if (state.scrolledFromFullSlots) {
                                WidgetsBinding.instance.addPostFrameCallback((
                                  _,
                                ) {
                                  _scrollToFullSlots();
                                  controller.updateScrolledFromFullSlots(false);
                                  controller.updateFullSlotsMultiSelectMode(
                                    false,
                                  );
                                  controller.updateFullSlotsWeekSelectMode(
                                    false,
                                  );
                                  controller.updateFullSlotsMonthSelectMode(
                                    false,
                                  );
                                });
                              }
                            }
                          },
                        ),
                        if (state.isFullSlotsMultiSelectMode ||
                            state.isFullSlotsWeekSelectMode ||
                            state.isFullSlotsMonthSelectMode) ...[
                          SizedBox(height: 12.h),
                          Center(
                            child: ElevatedButton(
                              onPressed: () {
                                if (state.isFullSlotsWeekSelectMode) {
                                  final today = DateTime(
                                    DateTime.now().year,
                                    DateTime.now().month,
                                    DateTime.now().day,
                                  );
                                  final int todayOffset = today.weekday % 7;
                                  final DateTime currentWeekSunday = today
                                      .subtract(Duration(days: todayOffset));

                                  if (state.selectedMonthlyDates.isEmpty) {
                                    _showInvalidWeekDialog(
                                      context,
                                      'Please select at least one week from the calendar.',
                                    );
                                    return;
                                  }

                                  for (final date
                                      in state.selectedMonthlyDates) {
                                    final int offset = date.weekday % 7;
                                    final sunday = DateTime(
                                      date.year,
                                      date.month,
                                      date.day,
                                    ).subtract(Duration(days: offset));
                                    if (!sunday.isAfter(currentWeekSunday)) {
                                      _showInvalidWeekDialog(
                                        context,
                                        'Please select future weeks only.\nCurrent and past weeks cannot be booked as Full Week.',
                                      );
                                      return;
                                    }
                                  }

                                  final newWeek =
                                      state.tempSelectedFullSlotsWeekNo ??
                                      state.selectedFullSlotsWeekNo;
                                  final newMonth =
                                      state.selectedFullSlotsMonth ??
                                      DateFormat(
                                        'yyyy-MM',
                                      ).format(state.selectedDate);
                                  final datesStr = DateFormat(
                                    'yyyy-MM-dd',
                                  ).format(state.selectedDate);

                                  // 1) Commit temp → permanent week number in state.
                                  controller.applySelectedFullSlotsWeekNo();
                                  controller.setAppliedFullSlotsMode('week');

                                  // 2) Force a fresh network request.
                                  ref.invalidate(
                                    fullSlotsDataProvider((
                                      sportId: widget.selectedSport.id,
                                      branchId: _branchId,
                                      dates: datesStr,
                                      weeks: newWeek.toString(),
                                      months: newMonth,
                                    )),
                                  );
                                  ref.invalidate(fullSlotsDataProvider);
                                } else if (state.isFullSlotsMultiSelectMode) {
                                  if (state.selectedMonthlyDates.isEmpty) {
                                    _showInvalidWeekDialog(
                                      context,
                                      'Please select at least one date from the calendar.',
                                    );
                                    return;
                                  }

                                  final sortedDates =
                                      state.selectedMonthlyDates.toList()
                                        ..sort();
                                  final newDatesStr = sortedDates
                                      .map(
                                        (d) =>
                                            DateFormat('yyyy-MM-dd').format(d),
                                      )
                                      .join(',');

                                  // Commit selection and set the mode
                                  controller.setSelectedFullSlotsDates(
                                    newDatesStr,
                                  );
                                  controller.setAppliedFullSlotsMode('date');

                                  final newWeek = state.selectedFullSlotsWeekNo;
                                  final newMonth =
                                      state.selectedFullSlotsMonth ??
                                      DateFormat(
                                        'yyyy-MM',
                                      ).format(state.selectedDate);

                                  // Force a fresh network request with the new dates
                                  ref.invalidate(
                                    fullSlotsDataProvider((
                                      sportId: widget.selectedSport.id,
                                      branchId: _branchId,
                                      dates: newDatesStr,
                                      weeks: newWeek.toString(),
                                      months: newMonth,
                                    )),
                                  );
                                  ref.invalidate(fullSlotsDataProvider);
                                }
                                _scrollToFullSlots();
                                controller.updateScrolledFromFullSlots(false);
                                controller.updateFullSlotsMultiSelectMode(
                                  false,
                                );
                                controller.updateFullSlotsWeekSelectMode(false);
                                controller.updateFullSlotsMonthSelectMode(
                                  false,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF007BFF),
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 24.w,
                                  vertical: 12.h,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                              ),
                              child: Text(
                                state.isFullSlotsWeekSelectMode
                                    ? 'Apply Selection'
                                    : 'Apply Date Selection',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (schedules.isNotEmpty) ...[
                          SizedBox(height: 16.h),
                          if (slotsResponseAsync != null &&
                              fullSlotsResponseAsync != null)
                            KeyedSubtree(
                              key: _fullSlotsKey,
                              child: fullSlotsResponseAsync.when(
                                loading: () => _buildShimmerFullSlots(),
                                error: (err, stack) => Container(
                                  height: 150.h,
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Failed to loading slots',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.sp,
                                      color: Colors.red,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                data: (fullSlotsResponse) {
                                  // If the schedule/slots call is still in-flight,
                                  // show a shimmer rather than hiding the section.
                                  if (slotsResponseAsync.isLoading) {
                                    return _buildShimmerFullSlots();
                                  }

                                  final slotsResponse =
                                      slotsResponseAsync.asData?.value;
                                  final schedules =
                                      slotsResponse?.schedules ??
                                      const <ScheduleModel>[];

                                  // Courts list: try schedule first, fall back to empty
                                  // so FullSlotsSection can still render via fullSlotsData alone.
                                  final schedule = schedules.isNotEmpty
                                      ? schedules.firstWhere(
                                          (s) =>
                                              s.branchId == _branchId &&
                                              s.sportId ==
                                                  widget.selectedSport.id,
                                          orElse: () => schedules.first,
                                        )
                                      : null;

                                  final hasSpecialDiscounts =
                                      ref
                                          .watch(signInResponseProvider)
                                          ?.isServiceAccessible(
                                            'special_discounts',
                                          ) ??
                                      false;

                                  return FullSlotsSection(
                                    isEnabled:
                                        !state.hasGeneralOrPrivilegeSelection,
                                    courts:
                                        schedule?.courts ??
                                        const <CourtModel>[],
                                    fullSlotsData: fullSlotsResponse.fullSlots,
                                    showDiscountUpgradeButton:
                                        !hasSpecialDiscounts,
                                    onDiscountUpgradeTap: () {
                                      final userRole =
                                          widget.role ??
                                          ref
                                              .read(currentUserProvider)
                                              ?.role
                                              ?.toUserRole() ??
                                          UserRole.member;
                                      final int index =
                                          userRole == UserRole.corporate
                                              ? 3
                                              : 4;
                                      RoleNavigationManager.navigateToProfile(
                                        context,
                                        userRole,
                                        initialTabIndex: index,
                                      );
                                    },
                                    selectedFullSlotCourts:
                                        state.selectedFullSlotCourts,
                                    selectedSlotType: state.selectedSlotType,
                                    isMonthCalendarModeActive:
                                        state.isFullSlotsMonthSelectMode,
                                    isWeekCalendarModeActive:
                                        state.isFullSlotsWeekSelectMode,
                                    isDateCalendarModeActive:
                                        state.isFullSlotsMultiSelectMode,
                                    appliedFullSlotsMode:
                                        state.appliedFullSlotsMode,
                                    onFullSlotSelected:
                                        controller.updateFullSlot,
                                    onSelectMonthFromCalendar: () {
                                      if (state.isFullSlotsMonthSelectMode) {
                                        _onFullSlotsCalendarTap(
                                          controller,
                                          isMonthSelect: true,
                                        );
                                        return;
                                      }

                                      _onFullSlotsCalendarTap(
                                        controller,
                                        isMonthSelect: true,
                                      );
                                      showFullSlotMonthDialog(
                                        fullSlotsResponse.fullSlots,
                                      );
                                    },
                                    onSelectWeeksFromCalendar: () =>
                                        _onFullSlotsCalendarTap(
                                          controller,
                                          isWeekSelect: true,
                                        ),
                                    onSelectDatesFromCalendar: () =>
                                        _onFullSlotsCalendarTap(
                                          controller,
                                          isMultiSelect: true,
                                        ),
                                  );
                                },
                              ),
                            )
                          else
                            const SizedBox(),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  if ((state.appliedFullSlotsMode == 'none' ||
                          (state.appliedFullSlotsMode == 'date' &&
                              state.selectedMonthlyDates.length <= 1)) &&
                      slotsResponseAsync != null)
                    slotsResponseAsync.when(
                      loading: () => _buildShimmerSlotsDisplay(),
                      error: (err, stack) {
                        debugPrint('Error loading slotsResponseAsync: $err');
                        debugPrint('Stacktrace: $stack');
                        return const SizedBox();
                      },
                      data: (slotsResponse) {
                        final schedules =
                            slotsResponse.schedules ?? const <ScheduleModel>[];
                        if (schedules.isNotEmpty) {
                          return _buildSlotsDisplay(
                            state,
                            controller,
                            schedules,
                            slotsResponse,
                            fullSlotsResponseAsync,
                          );
                        }
                        return const SizedBox(
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Text('No slots available for this date'),
                            ),
                          ),
                        );
                      },
                    )
                  else if ((state.appliedFullSlotsMode == 'none' ||
                          (state.appliedFullSlotsMode == 'date' &&
                              state.selectedMonthlyDates.length <= 1)) &&
                      multipleSlotsResponse != null &&
                      (multipleSlotsResponse.schedules ??
                              const <ScheduleModel>[])
                          .isNotEmpty)
                    _buildSlotsDisplay(
                      state,
                      controller,
                      multipleSlotsResponse.schedules ??
                          const <ScheduleModel>[],
                      multipleSlotsResponse,
                      fullSlotsResponseAsync,
                    ),
                ] else ...[
                  _buildMultipleSlotsView(
                    state,
                    controller,
                    fullSlotsResponseAsync,
                  ),
                ],
              ],
            ),
          ),

          SizedBox(height: 24.h),
        ],
      ),
    );
  }

  Widget _buildMultipleSlotsView(
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
    AsyncValue<FullSlotsResponseModel>? fullSlotsResponseAsync,
  ) {
    if (state.bookingStatus == BookingStatus.initial) {
      return const SizedBox.shrink(); // Hide the initial empty state as requested
    }

    if (state.bookingStatus == BookingStatus.loading) {
      return Padding(
        padding: EdgeInsets.only(top: 16.h),
        child: _buildShimmerSlotsDisplay(),
      );
    }

    if (state.bookingStatus == BookingStatus.error) {
      return Padding(
        padding: EdgeInsets.all(32.r),
        child: Column(
          children: [
            Icon(Icons.error_outline, size: 48.sp, color: Colors.red.shade300),
            SizedBox(height: 16.h),
            Text(
              state.errorMessage ?? 'Failed to calculate slots',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.red.shade400,
                fontSize: 14.sp,
              ),
            ),
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: () => _handleCalculate(state, controller),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final schedules = state.slotsResponse?.schedules ?? [];
    if (schedules.isEmpty) return const EmptyScheduleView();

    return _buildSlotsDisplay(
      state,
      controller,
      schedules,
      state.slotsResponse,
      fullSlotsResponseAsync,
    );
  }

  Widget _buildSlotsDisplay(
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
    List<ScheduleModel> schedules,
    ScheduleResponseModel? slotsResponse,
    AsyncValue<FullSlotsResponseModel>? fullSlotsResponseAsync,
  ) {
    final schedule = schedules.firstWhere(
      (s) => s.branchId == _branchId && s.sportId == widget.selectedSport.id,
      orElse: () => schedules.first,
    );
    final courts = schedule.courts ?? const <CourtModel>[];

    if (state.isMultipleSlot) {
      // Build courtNames map from the response itself to ensure correct labels
      final Map<int, String> courtNames = {};
      final responseSchedules =
          slotsResponse?.schedules ?? const <ScheduleModel>[];
      if (responseSchedules.isNotEmpty) {
        for (final s in responseSchedules) {
          for (final c in s.courts ?? const <CourtModel>[]) {
            final courtId = c.id;
            if (courtId == null) continue;
            final name = c.courtName;
            final hasRealName =
                name != null &&
                name.isNotEmpty &&
                double.tryParse(name) == null;
            courtNames[courtId] =
                'Court ${hasRealName ? name : (c.courtNo ?? courtId)}';
          }
        }
      }

      return MultipleSlotSummaryView(
        slotsResponse: slotsResponse,
        courtNames: courtNames,
        onNext: () => _handleNext(state, schedule),
        onCancel: () => Navigator.of(context).pop(),
        selectedSummarySlots: state.selectedSummarySlots,
        onToggle: controller.toggleSummarySlot,
        canShowPrivilegeSlots: _getPrivilegeSlotsGating().canShow,
        selectedCoaches: state.selectedCoaches,
        onCoachToggle: controller.toggleCoach,
        selectedDate: state.selectedDate,
      );
    }

    final gating = _getPrivilegeSlotsGating();

    return SlotSelectionView(
      state: state,
      controller: controller,
      courts: courts,
      currency: schedule.branch?.currency,
      fullSlotsData: fullSlotsResponseAsync?.value?.fullSlots,
      canShowPrivilegeSlots: gating.canShow,
      showUpgradeButton: gating.showUpgrade,
      onUpgradeTap: () {
        final userRole =
            widget.role ??
            ref.read(currentUserProvider)?.role?.toUserRole() ??
            UserRole.member;
        final int index = userRole == UserRole.corporate ? 3 : 4;
        RoleNavigationManager.navigateToProfile(
          context,
          userRole,
          initialTabIndex: index,
        );
      },
    );
  }

  Widget _buildCustomizeSlotsForm(
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
    List<CourtModel> courts,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FrequencyTabs(
          selectedType: state.repeatType,
          onTypeSelected: controller.updateRepeatType,
        ),
        SizedBox(height: 16.h),

        if (state.repeatType == RepeatType.monthly) ...[
          _buildMonthlyForm(state, controller, courts),
        ] else ...[
          if (state.repeatType == RepeatType.weekly ||
              state.repeatType == RepeatType.daily) ...[
            DayPickerWidget(
              weekDays: weekDays,
              selectedDays: state.selectedDays,
              onDayToggle: controller.updateDay,
            ),
            SizedBox(height: 12.h),
          ],

          // Date Range
          Row(
            children: [
              Expanded(
                child: _buildDateTimePicker(
                  label: AppStrings.startDate,
                  value: DateFormat(
                    'MMM dd, yyyy',
                  ).format(state.startDate ?? state.selectedDate),
                  textColor: state.startDate == null ? Colors.grey : null,
                  onTap: () async {
                    final firstDate = DateTime.now();
                    final rawInitial = state.startDate ?? state.selectedDate;
                    final initialDate = rawInitial.isBefore(firstDate)
                        ? firstDate
                        : rawInitial;
                    final date = await showDatePicker(
                      context: context,
                      initialDate: initialDate,
                      firstDate: firstDate,
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      builder: _buildPickerTheme,
                    );
                    if (date != null) controller.updateStartDate(date);
                  },
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildDateTimePicker(
                  label: AppStrings.endDate,
                  value: DateFormat('MMM dd, yyyy').format(
                    state.endDate ??
                        state.selectedDate.add(const Duration(days: 7)),
                  ),
                  textColor: state.endDate == null ? Colors.grey : null,
                  onTap: () async {
                    final firstDate = state.startDate ?? state.selectedDate;
                    final rawInitial =
                        state.endDate ??
                        state.selectedDate.add(const Duration(days: 7));
                    // Clamp: initialDate must not be before firstDate.
                    final initialDate = rawInitial.isBefore(firstDate)
                        ? firstDate
                        : rawInitial;
                    final date = await showDatePicker(
                      context: context,
                      initialDate: initialDate,
                      firstDate: firstDate,
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      builder: _buildPickerTheme,
                    );
                    if (date != null) controller.updateEndDate(date);
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),

          if (state.repeatType == RepeatType.weekly &&
              state.slotsResponse == null) ...[
            Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: const Color(0xFF343A40),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                'Define Start and End time below for your utilization slots only. Use Single slot option for full day, week or monthly option.',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 10.sp,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: 16.h),
          ],

          // Time Range
          Row(
            children: [
              Expanded(
                child: _buildDateTimePicker(
                  label: AppStrings.startTime,
                  value:
                      (state.startTime ?? const TimeOfDay(hour: 8, minute: 0))
                          .format(context),
                  textColor: state.startTime == null ? Colors.grey : null,
                  onTap: () async {
                    final primaryColor = widget.role != null
                        ? (RoleSidebarThemes.of(widget.role!).background
                                  as LinearGradient)
                              .colors
                              .first
                        : const Color(0xFF007BFF);
                    final time = await showSlotTimePicker(
                      context: context,
                      initialTime:
                          state.startTime ??
                          const TimeOfDay(hour: 8, minute: 0),
                      title: 'Select Start Time',
                      primaryColor: primaryColor,
                    );
                    if (time != null) {
                      controller.updateStartTime(time);
                      final curEnd =
                          state.endTime ??
                          const TimeOfDay(hour: 10, minute: 30);
                      final startM = time.hour * 60 + time.minute;
                      final endM = curEnd.hour * 60 + curEnd.minute;
                      if (endM <= startM) {
                        final newEndM = (startM + 60) <= 1440
                            ? (startM + 60)
                            : (startM + 30 <= 1440 ? startM + 30 : 1440);
                        final adjustedEnd = TimeOfDay(
                          hour: (newEndM ~/ 60) % 24,
                          minute: newEndM % 60,
                        );
                        controller.updateEndTime(adjustedEnd);
                      }
                    }
                  },
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildDateTimePicker(
                  label: AppStrings.endTime,
                  value:
                      (state.endTime ?? const TimeOfDay(hour: 10, minute: 30))
                          .format(context),
                  textColor: state.endTime == null ? Colors.grey : null,
                  onTap: () async {
                    final primaryColor = widget.role != null
                        ? (RoleSidebarThemes.of(widget.role!).background
                                  as LinearGradient)
                              .colors
                              .first
                        : const Color(0xFF007BFF);
                    final minEndTime =
                        state.startTime ?? const TimeOfDay(hour: 8, minute: 0);
                    final time = await showSlotTimePicker(
                      context: context,
                      initialTime:
                          state.endTime ??
                          const TimeOfDay(hour: 10, minute: 30),
                      minTime: minEndTime,
                      minInclusive: false,
                      title: 'Select End Time',
                      primaryColor: primaryColor,
                    );
                    if (time != null) controller.updateEndTime(time);
                  },
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
        ],

        SizedBox(height: 24.h),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: state.isConfigValid
                ? () => _handleCalculate(state, controller)
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(
                0xFF26324A,
              ), // Updated to theme dark navy
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(vertical: 14.h), // Slightly taller
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              'Calculate Slots & Pricing',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 14.sp,
              ),
            ),
          ),
        ),
      ],
    );

    //   Container(
    //   padding: EdgeInsets.all(16.r),
    //   decoration: BoxDecoration(
    //     color: Colors.white,
    //     borderRadius: BorderRadius.circular(12.r),
    //     border: Border.all(color: Colors.grey.shade300, width: 1.w),
    //   ),
    //   child: ,
    // );
  }

  Widget _buildPickerTheme(BuildContext context, Widget? child) {
    final primaryColor = widget.role != null
        ? (RoleSidebarThemes.of(widget.role!).background as LinearGradient)
              .colors
              .first
        : const Color(0xFF007BFF);

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.light(
          primary: primaryColor,
          onPrimary: Colors.white,
          primaryContainer: primaryColor.withValues(alpha: 0.12),
          onPrimaryContainer: primaryColor,
          surface: Colors.white,
          onSurface: Colors.black87,
        ),
        dialogTheme: DialogThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: primaryColor,
            textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      child: child!,
    );
  }

  Widget _buildDateTimePicker({
    required String label,
    required String value,
    required VoidCallback onTap,
    Color? textColor,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 4.w,
      ), // Added horizontal padding as requested
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11.sp, // Reduced font size
              fontWeight: FontWeight.w700,
              color: const Color(0xFF424242),
            ),
          ),
          SizedBox(height: 6.h),
          InkWell(
            onTap: onTap,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 12.w,
                vertical: 10.h,
              ), // Reduced vertical padding
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.black87, width: 1.2),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      value,
                      style: GoogleFonts.poppins(
                        fontSize: 11.sp, // Reduced font size
                        color: textColor ?? Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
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

  void _handleCalculate(
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
  ) async {
    controller.setBookingStatus(BookingStatus.loading);
    try {
      final repository = ref.read(bookingRepositoryProvider);

      DateTime startDate = state.startDate ?? state.selectedDate;
      DateTime endDate =
          state.endDate ?? state.selectedDate.add(const Duration(days: 7));
      final resolvedStartTime =
          state.startTime ?? const TimeOfDay(hour: 8, minute: 0);
      final resolvedEndTime =
          state.endTime ?? const TimeOfDay(hour: 10, minute: 30);
      List<String> selectedDays = [];

      if (state.repeatType == RepeatType.weekly ||
          state.repeatType == RepeatType.daily) {
        selectedDays = _getSelectedDaysList(state);
      } else if (state.repeatType == RepeatType.monthly) {
        // Parse Monthly Dates
        if (state.selectedStartMonth.isNotEmpty) {
          try {
            startDate = DateFormat(
              'MMMM, yyyy',
            ).parse(state.selectedStartMonth);
          } catch (_) {}
        }
        if (state.selectedEndMonth.isNotEmpty) {
          try {
            final endParsed = DateFormat(
              'MMMM, yyyy',
            ).parse(state.selectedEndMonth);
            endDate = DateTime(
              endParsed.year,
              endParsed.month + 1,
              0,
            ); // Last day of month
          } catch (_) {}
        }

        if (state.isFixedDaysOfWeeks) {
          selectedDays = _getSelectedMonthlyWeekDays(state);
        } else if (state.isFixedDates) {
          selectedDays = _getDaysFromMonthlyDates(state);
        }
      }

      String? repeatTypeStr;
      if (state.repeatType == RepeatType.daily) {
        repeatTypeStr = 'every day';
      } else if (state.repeatType == RepeatType.weekly) {
        repeatTypeStr = 'every week';
      } else if (state.repeatType == RepeatType.monthly) {
        repeatTypeStr = 'every month';
      }

      String? formattedStartDate;
      String? formattedEndDate;
      if (state.repeatType == RepeatType.monthly) {
        formattedStartDate = DateFormat('yyyy-MM').format(startDate);
        formattedEndDate = DateFormat('yyyy-MM').format(endDate);
      } else {
        formattedStartDate = DateFormat('yyyy-MM-dd').format(startDate);
        formattedEndDate = DateFormat('yyyy-MM-dd').format(endDate);
      }

      final Map<String, List<String>> fixedWeeks = {};
      if (state.repeatType == RepeatType.monthly && state.isFixedDaysOfWeeks) {
        final dayNames = [
          'Sunday',
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
        ];
        for (
          int weekIdx = 0;
          weekIdx < state.monthlyWeekDaysList.length;
          weekIdx++
        ) {
          final List<String> daysInWeek = [];
          final week = state.monthlyWeekDaysList[weekIdx];
          for (int dayIdx = 0; dayIdx < week.length; dayIdx++) {
            if (week[dayIdx]) {
              daysInWeek.add(dayNames[dayIdx]);
            }
          }
          if (daysInWeek.isNotEmpty) {
            fixedWeeks[(weekIdx + 1).toString()] = daysInWeek;
          }
        }
      }

      final List<String>? fixedDates =
          state.repeatType == RepeatType.monthly && state.isFixedDates
          ? state.selectedMonthlyDates
                .map((date) => date.day.toString())
                .toList()
          : null;

      ScheduleResponseModel? response;
      List<CoachCardData>? coaches;

      if (state.isMultipleSlot) {
        final bookingReqData = _buildBookingRequestData(state);
        final results = await Future.wait([
          repository.getSlotsNew(
            sportId: widget.selectedSport.id,
            branchId: _branchId,
            date: DateFormat('yyyy-MM-dd').format(startDate),
            isMultipleRepeatedSlot: 1,
            days: selectedDays.isNotEmpty ? selectedDays : null,
            courtIds: state.selectedCourtIds.toList(),
            startDate: formattedStartDate,
            endDate: formattedEndDate,
            startTime: _formatTimeForApi(resolvedStartTime).trim(),
            endTime: _formatTimeForApi(resolvedEndTime).trim(),
            type: repeatTypeStr,
            monthType: state.repeatType == RepeatType.monthly
                ? (state.isFixedDates
                      ? 'fixed_dates'
                      : (state.isFixedDaysOfWeeks
                            ? 'fixed_days_of_weeks'
                            : null))
                : null,
            fixedDates: fixedDates,
            fixedWeeks: fixedWeeks.isNotEmpty ? fixedWeeks : null,
          ),
          repository.getBookingCoaches(
            branchId: _branchId,
            sport: widget.selectedSport.sportsName,
            coachIds: const [],
            datesAndSlots: const [],
            bookingRequestData: bookingReqData,
          ),
        ]);
        response = results[0] as ScheduleResponseModel;
        coaches = results[1] as List<CoachCardData>;
      } else {
        response = await repository.getSlotsNew(
          sportId: widget.selectedSport.id,
          branchId: _branchId,
          date: DateFormat('yyyy-MM-dd').format(startDate),
          isMultipleRepeatedSlot: 1,
          days: selectedDays.isNotEmpty ? selectedDays : null,
          courtIds: state.selectedCourtIds.toList(),
          startDate: formattedStartDate,
          endDate: formattedEndDate,
          startTime: _formatTimeForApi(resolvedStartTime).trim(),
          endTime: _formatTimeForApi(resolvedEndTime).trim(),
          type: repeatTypeStr,
          monthType: state.repeatType == RepeatType.monthly
              ? (state.isFixedDates
                    ? 'fixed_dates'
                    : (state.isFixedDaysOfWeeks ? 'fixed_days_of_weeks' : null))
              : null,
          fixedDates: fixedDates,
          fixedWeeks: fixedWeeks.isNotEmpty ? fixedWeeks : null,
        );
      }

      controller.setBookingStatus(
        BookingStatus.success,
        response: response,
        coaches: coaches,
      );
    } catch (e) {
      controller.setBookingStatus(BookingStatus.error, error: e.toString());
    }
  }

  List<String> _getSelectedDaysList(SelectedClubBookingState state) {
    List<String> days = [];
    for (int i = 0; i < state.selectedDays.length; i++) {
      if (state.selectedDays[i]) {
        days.add(weekDays[i]);
      }
    }
    return days;
  }

  String _formatTimeForApi(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  List<String> _getSelectedMonthlyWeekDays(SelectedClubBookingState state) {
    final dayNames = [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];
    final selectedDayNames = <String>{};
    for (var week in state.monthlyWeekDaysList) {
      for (int i = 0; i < week.length; i++) {
        if (week[i]) selectedDayNames.add(dayNames[i]);
      }
    }
    return selectedDayNames.toList();
  }

  List<String> _getDaysFromMonthlyDates(SelectedClubBookingState state) {
    final dayNames = [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];
    final selectedDayNames = <String>{};
    for (var date in state.selectedMonthlyDates) {
      // DateTime.weekday: 1=Mon, 7=Sun. Our list: 0=Sun, 1=Mon.
      selectedDayNames.add(dayNames[date.weekday % 7]);
    }
    return selectedDayNames.toList();
  }

  Widget _buildMonthlyForm(
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
    List<CourtModel> courts,
  ) {
    final apiAction = state.pageMonth == 0
        ? 'prev'
        : (state.calendarAction == 'prev' ? 'prev' : 'next');
    final apiPageMonth = state.pageMonth == 0
        ? 0
        : (state.calendarAction == 'prev'
              ? state.pageMonth
              : state.pageMonth - 1);

    final providerKey = (
      sportId: widget.selectedSport.id,
      branchId: _branchId,
      date: DateFormat('yyyy-MM-dd').format(initialFetchDate),
      action: apiAction,
      pageMonth: apiPageMonth,
    );

    final calendarAsync = ref.watch(calendarDataProvider(providerKey));

    // Keep state.apiCalendar in sync (same pattern as single-slot mode)
    ref.listen(calendarDataProvider(providerKey), (prev, next) {
      if (next.hasValue) {
        controller.updateApiCalendar(
          next.value?.calendar,
          pagination: next.value?.pagination,
        );
      }
    });

    // Merge: prefer accumulated state calendar + newly fetched data so that
    // switching months never leaves future cells blank while loading.
    final List<dynamic>? fetchedCalendar = calendarAsync.asData?.value.calendar;
    final List<dynamic>? apiCalendar;
    if (fetchedCalendar == null) {
      apiCalendar = state.apiCalendar;
    } else if (state.apiCalendar == null) {
      apiCalendar = fetchedCalendar;
    } else {
      final Map<String, dynamic> merged = {};
      for (var item in state.apiCalendar!) {
        final dateStr = item is Map ? item['date'] : item.date;
        if (dateStr != null) merged[dateStr] = item;
      }
      for (var item in fetchedCalendar) {
        final dateStr = item is Map ? item['date'] : item.date;
        if (dateStr != null) merged[dateStr] = item;
      }
      apiCalendar = merged.values.toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          child: Row(
            children: [
              _buildCheckbox(
                label: 'Fixed Dates',
                value: state.isFixedDates,
                onChanged: (val) => controller.toggleFixedDates(val ?? true),
              ),
              SizedBox(
                width: 24.w,
              ), // Increased spacing between the two options
              _buildCheckbox(
                label: 'Fixed Days Of Weeks',
                value: state.isFixedDaysOfWeeks,
                onChanged: (val) =>
                    controller.toggleFixedDaysOfWeeks(val ?? true),
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),

        if (state.isFixedDates) ...[
          BookingCalendarSection(
            currentDate: state.currentDate,
            selectedDate: state.selectedDate,
            selectedDates: state.selectedMonthlyDates,
            apiCalendar: apiCalendar,
            pageMonth: state.pageMonth,
            isLoading: calendarAsync.isLoading,
            onPreviousMonth: () => controller.goToPrevMonth(),
            onNextMonth: () => controller.goToNextMonth(),
            onDateSelected: controller.toggleMonthlyDate,
          ),
          SizedBox(height: 16.h),
        ] else if (state.isFixedDaysOfWeeks) ...[
          _buildFixedDaysOfWeeks(state, controller),
          SizedBox(height: 16.h),
        ],

        Row(
          children: [
            Expanded(
              child: _buildDateTimePicker(
                label: 'Start Month',
                value: state.selectedStartMonth.isEmpty
                    ? DateFormat('MMMM, yyyy').format(DateTime.now())
                    : state.selectedStartMonth,
                textColor: state.selectedStartMonth.isEmpty
                    ? Colors.grey
                    : null,
                onTap: () =>
                    _showMonthPicker(context, controller, isStart: true),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildDateTimePicker(
                label: 'End Month',
                value: state.selectedEndMonth.isEmpty
                    ? DateFormat('MMMM, yyyy').format(
                        DateTime(DateTime.now().year, DateTime.now().month + 5),
                      )
                    : state.selectedEndMonth,
                textColor: state.selectedEndMonth.isEmpty ? Colors.grey : null,
                onTap: () =>
                    _showMonthPicker(context, controller, isStart: false),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        Row(
          children: [
            Expanded(
              child: _buildDateTimePicker(
                label: 'Start Time',
                value: (state.startTime ?? const TimeOfDay(hour: 8, minute: 0))
                    .format(context),
                textColor: state.startTime == null ? Colors.grey : null,
                onTap: () async {
                  final primaryColor = widget.role != null
                      ? (RoleSidebarThemes.of(widget.role!).background
                                as LinearGradient)
                            .colors
                            .first
                      : const Color(0xFF007BFF);
                  final time = await showSlotTimePicker(
                    context: context,
                    initialTime:
                        state.startTime ?? const TimeOfDay(hour: 8, minute: 0),
                    title: 'Select Start Time',
                    primaryColor: primaryColor,
                  );
                  if (time != null) {
                    controller.updateStartTime(time);
                    final curEnd =
                        state.endTime ?? const TimeOfDay(hour: 10, minute: 30);
                    final startM = time.hour * 60 + time.minute;
                    final endM = curEnd.hour * 60 + curEnd.minute;
                    if (endM <= startM) {
                      final newEndM = (startM + 60) <= 1440
                          ? (startM + 60)
                          : (startM + 30 <= 1440 ? startM + 30 : 1440);
                      final adjustedEnd = TimeOfDay(
                        hour: (newEndM ~/ 60) % 24,
                        minute: newEndM % 60,
                      );
                      controller.updateEndTime(adjustedEnd);
                    }
                  }
                },
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _buildDateTimePicker(
                label: 'End Time',
                value: (state.endTime ?? const TimeOfDay(hour: 10, minute: 30))
                    .format(context),
                textColor: state.endTime == null ? Colors.grey : null,
                onTap: () async {
                  final primaryColor = widget.role != null
                      ? (RoleSidebarThemes.of(widget.role!).background
                                as LinearGradient)
                            .colors
                            .first
                      : const Color(0xFF007BFF);
                  final minEndTime =
                      state.startTime ?? const TimeOfDay(hour: 8, minute: 0);
                  final time = await showSlotTimePicker(
                    context: context,
                    initialTime:
                        state.endTime ?? const TimeOfDay(hour: 10, minute: 30),
                    minTime: minEndTime,
                    minInclusive: false,
                    title: 'Select End Time',
                    primaryColor: primaryColor,
                  );
                  if (time != null) controller.updateEndTime(time);
                },
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Court',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                  color: const Color(0xFF424242),
                ),
              ),
              SizedBox(height: 8.h),
              _buildCourtCheckboxes(state, controller, courts),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCheckbox({
    required String label,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 14.r,
            height: 14.r,
            decoration: BoxDecoration(
              color: value ? const Color(0xFF26324A) : Colors.transparent,
              borderRadius: BorderRadius.circular(4.r),
              border: Border.all(
                color: value ? const Color(0xFF26324A) : Colors.black87,
                width: 1.2,
              ),
            ),
            alignment: Alignment.center,
            child: value
                ? Icon(Icons.check, size: 10.r, color: Colors.white)
                : null,
          ),
          SizedBox(width: 8.w),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11.sp,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownRow({
    required String label1,
    required String label2,
    required String value1,
    required String value2,
    VoidCallback? onTap1,
    VoidCallback? onTap2,
    Color? textColor1,
    Color? textColor2,
  }) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label1,
                style: GoogleFonts.poppins(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 4.h),
              _buildSimpleDropdown(value1, onTap1, textColor: textColor1),
            ],
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label2,
                style: GoogleFonts.poppins(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 4.h),
              _buildSimpleDropdown(value2, onTap2, textColor: textColor2),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSimpleDropdown(
    String value,
    VoidCallback? onTap, {
    Color? textColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                value,
                style: GoogleFonts.poppins(fontSize: 10.sp, color: textColor),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.keyboard_arrow_down, size: 16.r, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildCourtCheckboxes(
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
    List<CourtModel> courts,
  ) {
    // If the schedule API hasn't returned courts yet, show a helpful message.
    if (courts.isEmpty) {
      return Text(
        'Court data will appear after the slots are loaded.',
        style: GoogleFonts.poppins(fontSize: 10.sp, color: Colors.grey),
      );
    }
    return Wrap(
      spacing: 8.w,
      runSpacing: 4.h,
      children: courts.map((court) {
        final courtId = court.id ?? 0;
        final courtName = court.courtName;
        final hasRealName =
            courtName != null &&
            courtName.isNotEmpty &&
            double.tryParse(courtName) == null;
        final label =
            '${AppStrings.courtLabel} ${hasRealName ? courtName : (court.courtNo ?? courtId)}';
        final isSelected = state.selectedCourtIds.contains(courtId);
        return GestureDetector(
          onTap: () => controller.toggleCourtSelection(courtId),
          behavior: HitTestBehavior.opaque,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14.r,
                height: 14.r,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF26324A)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(4.r),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF26324A)
                        : Colors.black87,
                    width: 1.2,
                  ),
                ),
                alignment: Alignment.center,
                child: isSelected
                    ? Icon(Icons.check, size: 10.r, color: Colors.white)
                    : null,
              ),
              SizedBox(width: 8.w),
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  void _showMonthPicker(
    BuildContext context,
    SelectedClubBookingController controller, {
    required bool isStart,
  }) {
    final state = ref.read(
      selectedClubBookingControllerProvider(widget.selectedDate),
    );
    final now = DateTime.now();
    List<String> months = List.generate(72, (index) {
      final date = DateTime(now.year, now.month + index);
      return DateFormat('MMMM, yyyy').format(date);
    });

    if (!isStart && state.selectedStartMonth.isNotEmpty) {
      try {
        final startParsed = DateFormat(
          'MMMM, yyyy',
        ).parse(state.selectedStartMonth);
        final startMonthDate = DateTime(startParsed.year, startParsed.month);
        months = months.where((m) {
          try {
            final dateParsed = DateFormat('MMMM, yyyy').parse(m);
            final currentMonthDate = DateTime(
              dateParsed.year,
              dateParsed.month,
            );
            return !currentMonthDate.isBefore(startMonthDate);
          } catch (_) {
            return true;
          }
        }).toList();
      } catch (_) {}
    }

    showDialog(
      context: context,
      builder: (context) {
        final currentSelection = isStart
            ? state.selectedStartMonth
            : state.selectedEndMonth;
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 16.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isStart ? 'Select Start Month' : 'Select End Month',
                      style: GoogleFonts.poppins(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      isStart
                          ? 'Select the starting month of your recurring booking.'
                          : 'Select the ending month of your recurring booking.',
                      style: GoogleFonts.poppins(
                        fontSize: 11.sp,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Container(
                      width: double.infinity,
                      height: 1.h,
                      color: Colors.grey.shade200,
                    ),
                    SizedBox(height: 12.h),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: 320.h),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: months.length,
                        itemBuilder: (context, index) {
                          final monthStr = months[index];
                          final isSelected = currentSelection == monthStr;
                          return Padding(
                            padding: EdgeInsets.only(bottom: 8.h),
                            child: InkWell(
                              onTap: () {
                                if (isStart) {
                                  controller.updateMonthlyMonths(
                                    start: monthStr,
                                  );
                                  if (state.selectedEndMonth.isNotEmpty) {
                                    try {
                                      final startParsed = DateFormat(
                                        'MMMM, yyyy',
                                      ).parse(monthStr);
                                      final endParsed = DateFormat(
                                        'MMMM, yyyy',
                                      ).parse(state.selectedEndMonth);
                                      if (startParsed.isAfter(endParsed)) {
                                        controller.updateMonthlyMonths(
                                          start: monthStr,
                                          end: monthStr,
                                        );
                                      }
                                    } catch (_) {}
                                  }
                                } else {
                                  controller.updateMonthlyMonths(end: monthStr);
                                }
                                Navigator.pop(context);
                              },
                              borderRadius: BorderRadius.circular(10.r),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.w,
                                  vertical: 12.h,
                                ),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(
                                          0xFF007BFF,
                                        ).withOpacity(0.06)
                                      : Colors.white,
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF007BFF)
                                        : Colors.grey.shade200,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      monthStr,
                                      style: GoogleFonts.poppins(
                                        fontSize: 13.sp,
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? const Color(0xFF007BFF)
                                            : Colors.black87,
                                      ),
                                    ),
                                    if (isSelected)
                                      Icon(
                                        Icons.check_circle_rounded,
                                        color: const Color(0xFF007BFF),
                                        size: 18.sp,
                                      )
                                    else
                                      Icon(
                                        Icons.circle_outlined,
                                        color: Colors.grey.shade300,
                                        size: 18.sp,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 14.h,
                right: 14.w,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(50.r),
                    child: Container(
                      width: 28.w,
                      height: 28.w,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.close_rounded,
                          size: 16.sp,
                          color: Colors.black54,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFixedDaysOfWeeks(
    SelectedClubBookingState state,
    SelectedClubBookingController controller,
  ) {
    final weeks = ['1st Week', '2nd Week', '3rd Week', '4th Week', '5th Week'];
    final days = [
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(weeks.length, (weekIndex) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: weekIndex == weeks.length - 1 ? 0 : 20.h,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  weeks[weekIndex],
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                    color: const Color(0xFF424242),
                  ),
                ),
                SizedBox(height: 12.h),
                Wrap(
                  spacing: 16.w,
                  runSpacing: 12.h,
                  children: List.generate(days.length, (dayIndex) {
                    final isSelected =
                        state.monthlyWeekDaysList[weekIndex][dayIndex];
                    return GestureDetector(
                      onTap: () =>
                          controller.toggleMonthlyWeekDay(weekIndex, dayIndex),
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 14.r,
                            height: 14.r,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF26324A)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(4.r),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF26324A)
                                    : Colors.black87,
                                width: 1.2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: isSelected
                                ? Icon(
                                    Icons.check,
                                    size: 10.r,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            days[dayIndex],
                            style: GoogleFonts.poppins(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 20.h),
      child: Column(
        children: [
          const SelectedClubCardShimmer(),
          SizedBox(height: 16.h),
          Shimmer.fromColors(
            baseColor: const Color(0xFFE5E7EB),
            highlightColor: const Color(0xFFF8FAFC),
            child: Container(
              height: 150.h,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: const Color(0xFFE4E8EF), width: 1.w),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerFullSlots() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Container(
        height: 150.h,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
        ),
      ),
    );
  }

  Widget _buildShimmerSlotsDisplay() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w),
        child: Column(
          children: List.generate(
            3,
            (index) => Container(
              height: 100.h,
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 16.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

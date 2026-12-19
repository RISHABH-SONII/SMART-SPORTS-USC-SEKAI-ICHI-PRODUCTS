import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/bookings/widgets/common_slot_widgets.dart';

import '../models/calendar_response_model.dart';
import '../models/schedule_response_model.dart';
import '../widgets/coach_card.dart';

const _sentinel = Object();

enum RepeatType { daily, weekly, monthly }

enum BookingStatus { initial, loading, success, error }

class SelectedClubBookingState {
  final bool isSingleSlot;
  final bool isMultipleSlot;
  final bool showCustomizeSlots;
  final bool isNextActive;
  final String selectedFrequency;
  final List<bool> selectedDays;
  final DateTime currentDate;
  final DateTime selectedDate;
  final int? selectedSlotIndex;
  final String? selectedCourt;
  final String? selectedSlotType;
  final String? selectedSlot;
  final String? selectedTime;
  final Map<String, bool> selectedPrivilegeSlots;
  final Map<String, bool> selectedPrivilegeBundles;
  final Map<String, bool> selectedGeneralSlots;
  final Map<String, bool> selectedGeneralBundles;
  final DateTime? startDate;
  final DateTime? endDate;
  final TimeOfDay? startTime;
  final TimeOfDay? endTime;
  final bool isFixedDates;
  final bool isFixedDaysOfWeeks;
  final String selectedStartMonth;
  final String selectedEndMonth;
  final List<bool> selectedCourts;
  final RepeatType repeatType;
  final BookingStatus bookingStatus;
  final ScheduleResponseModel? slotsResponse;
  final Set<int> selectedCourtIds;
  final Set<DateTime> selectedMonthlyDates; // For multi-select calendar
  final List<List<bool>>? monthlyWeekDays; // 5 weeks x 7 days
  final String? errorMessage;
  final Set<String> selectedSummarySlots; // Format: "category_courtId"
  final Map<String, bool> selectedCoaches;
  final List<dynamic>? apiCalendar;
  final Set<String> selectedFullSlotCourts; // Format: "Court 1", "Court 2"
  final bool scrolledFromFullSlots;
  final bool isFullSlotsMultiSelectMode;
  final bool isFullSlotsWeekSelectMode;
  final bool isFullSlotsMonthSelectMode;
  final int pageMonth;
  final String? calendarAction;
  final CalendarPaginationModel? apiCalendarPagination;
  final String selectedFullSlotsWeekNo;
  final String? tempSelectedFullSlotsWeekNo;
  final String? selectedFullSlotsMonth;
  final String? selectedFullSlotsDates;   // comma-separated yyyy-MM-dd, set when user applies date selection
  final String appliedFullSlotsMode;
  final List<CoachCardData>? coaches;

  SelectedClubBookingState({
    required this.isSingleSlot,
    required this.isMultipleSlot,
    required this.showCustomizeSlots,
    required this.isNextActive,
    required this.selectedFrequency,
    required this.selectedDays,
    required this.currentDate,
    required this.selectedDate,
    this.selectedSlotIndex,
    this.selectedCourt,
    this.selectedSlotType,
    this.selectedSlot,
    this.selectedTime,
    required this.selectedPrivilegeSlots,
    required this.selectedPrivilegeBundles,
    required this.selectedGeneralSlots,
    required this.selectedGeneralBundles,
    this.startDate,
    this.endDate,
    this.startTime,
    this.endTime,
    required this.isFixedDates,
    required this.isFixedDaysOfWeeks,
    required this.selectedStartMonth,
    required this.selectedEndMonth,
    required this.selectedCourts,
    required this.repeatType,
    required this.bookingStatus,
    this.slotsResponse,
    required this.selectedCourtIds,
    required this.selectedMonthlyDates,
    this.monthlyWeekDays,
    this.errorMessage,
    required this.selectedSummarySlots,
    required this.selectedCoaches,
    this.apiCalendar,
    required this.selectedFullSlotCourts,
    required this.scrolledFromFullSlots,
    required this.isFullSlotsMultiSelectMode,
    required this.isFullSlotsWeekSelectMode,
    required this.isFullSlotsMonthSelectMode,
    required this.pageMonth,
    this.calendarAction,
    this.apiCalendarPagination,
    required this.selectedFullSlotsWeekNo,
    this.tempSelectedFullSlotsWeekNo,
    this.selectedFullSlotsMonth,
    this.selectedFullSlotsDates,
    required this.appliedFullSlotsMode,
    this.coaches,
  });

  List<List<bool>> get monthlyWeekDaysList =>
      monthlyWeekDays ?? List.generate(5, (_) => List.generate(7, (_) => false));

  bool get hasGeneralOrPrivilegeSelection {
    final hasPrivilegeSelection =
        selectedPrivilegeSlots.values.any((selected) => selected == true) ||
        selectedPrivilegeBundles.values.any((selected) => selected == true);
    final hasGeneralSelection =
        selectedGeneralSlots.values.any((selected) => selected == true) ||
        selectedGeneralBundles.values.any((selected) => selected == true);
    return hasPrivilegeSelection || hasGeneralSelection;
  }

  bool get isSelectionValid {
    if (isSingleSlot) {
      final hasFullSlotSelection = selectedCourt != null && selectedSlotType != null;
      final hasPrivilegeSlotSelection = selectedPrivilegeSlots.values.any(
        (selected) => selected == true,
      );
      final hasPrivilegeBundleSelection = selectedPrivilegeBundles.values.any(
        (selected) => selected == true,
      );
      final hasGeneralSlotSelection = selectedGeneralSlots.values.any(
        (selected) => selected == true,
      );
      final hasGeneralBundleSelection = selectedGeneralBundles.values.any(
        (selected) => selected == true,
      );
      return hasFullSlotSelection ||
          hasPrivilegeSlotSelection ||
          hasPrivilegeBundleSelection ||
          hasGeneralSlotSelection ||
          hasGeneralBundleSelection;
    } else {
      if (slotsResponse != null) {
        return selectedSummarySlots.isNotEmpty;
      }
      return false;
    }
  }

  bool get isConfigValid {
    final hasCourts = selectedCourtIds.isNotEmpty;
    if (repeatType == RepeatType.daily) {
      return startDate != null &&
          endDate != null &&
          startTime != null &&
          endTime != null;
    } else if (repeatType == RepeatType.weekly) {
      return startDate != null &&
          endDate != null &&
          startTime != null &&
          endTime != null &&
          selectedDays.any((selected) => selected == true);
    } else if (repeatType == RepeatType.monthly) {
      final hasMonths = selectedStartMonth.isNotEmpty && selectedEndMonth.isNotEmpty;
      final hasDaysOrDates = isFixedDates
          ? selectedMonthlyDates.isNotEmpty
          : monthlyWeekDaysList.any((week) => week.any((day) => day == true));
      return hasMonths && hasDaysOrDates && hasCourts;
    }
    return false;
  }

  factory SelectedClubBookingState.initial(DateTime initialDate) {
    final sundayOffset = initialDate.weekday % 7;
    final sunday = initialDate.subtract(Duration(days: sundayOffset));
    final wednesday = sunday.add(const Duration(days: 3));
    final initialFsDayOfYear = wednesday.difference(DateTime(wednesday.year, 1, 1)).inDays + 1;
    final initialFsWeekNo = ((initialFsDayOfYear - wednesday.weekday + 10) / 7).floor();

    return SelectedClubBookingState(
      isSingleSlot: true,
      isMultipleSlot: false,
      showCustomizeSlots: false,
      isNextActive: false,
      selectedFrequency: 'Every Day',
      selectedDays: List.generate(7, (_) => true),
      currentDate: initialDate,
      selectedDate: initialDate,
      selectedPrivilegeSlots: {},
      selectedPrivilegeBundles: {},
      selectedGeneralSlots: {},
      selectedGeneralBundles: {},
      startDate: null,
      endDate: null,
      startTime: null,
      endTime: null,
      isFixedDates: true,
      isFixedDaysOfWeeks: false,
      selectedStartMonth: '',
      selectedEndMonth: '',
      selectedCourts: List.generate(3, (_) => false),
      repeatType: RepeatType.daily,
      bookingStatus: BookingStatus.initial,
      selectedCourtIds: {},
      selectedMonthlyDates: {
        DateTime(initialDate.year, initialDate.month, initialDate.day),
      },
      monthlyWeekDays: List.generate(5, (_) => List.generate(7, (_) => false)),
      selectedSummarySlots: {},
      selectedCoaches: {},
      apiCalendar: null,
      selectedFullSlotCourts: {},
      scrolledFromFullSlots: false,
      isFullSlotsMultiSelectMode: false,
      isFullSlotsWeekSelectMode: false,
      isFullSlotsMonthSelectMode: false,
      pageMonth: 0,
      calendarAction: null,
      apiCalendarPagination: null,
      selectedFullSlotsWeekNo: initialFsWeekNo.toString(),
      tempSelectedFullSlotsWeekNo: initialFsWeekNo.toString(),
      selectedFullSlotsMonth: DateFormat('yyyy-MM').format(initialDate),
      selectedFullSlotsDates: null,
      appliedFullSlotsMode: 'none',
      coaches: null,
    );
  }

  SelectedClubBookingState copyWith({
    bool? isSingleSlot,
    bool? isMultipleSlot,
    bool? showCustomizeSlots,
    bool? isNextActive,
    String? selectedFrequency,
    List<bool>? selectedDays,
    DateTime? currentDate,
    DateTime? selectedDate,
    Object? selectedSlotIndex = _sentinel,
    Object? selectedCourt = _sentinel,
    Object? selectedSlotType = _sentinel,
    Object? selectedSlot = _sentinel,
    Object? selectedTime = _sentinel,
    Map<String, bool>? selectedPrivilegeSlots,
    Map<String, bool>? selectedPrivilegeBundles,
    Map<String, bool>? selectedGeneralSlots,
    Map<String, bool>? selectedGeneralBundles,
    Object? startDate = _sentinel,
    Object? endDate = _sentinel,
    Object? startTime = _sentinel,
    Object? endTime = _sentinel,
    bool? isFixedDates,
    bool? isFixedDaysOfWeeks,
    String? selectedStartMonth,
    String? selectedEndMonth,
    List<bool>? selectedCourts,
    RepeatType? repeatType,
    BookingStatus? bookingStatus,
    // ScheduleResponseModel? slotsResponse,
    Object? slotsResponse = _sentinel,
    Set<int>? selectedCourtIds,
    Set<DateTime>? selectedMonthlyDates,
    List<List<bool>>? monthlyWeekDays,
    String? errorMessage,
    Set<String>? selectedSummarySlots,
    Map<String, bool>? selectedCoaches,
    List<dynamic>? apiCalendar,
    Set<String>? selectedFullSlotCourts,
    bool? scrolledFromFullSlots,
    bool? isFullSlotsMultiSelectMode,
    bool? isFullSlotsWeekSelectMode,
    bool? isFullSlotsMonthSelectMode,
    int? pageMonth,
    String? calendarAction,
    CalendarPaginationModel? apiCalendarPagination,
    String? selectedFullSlotsWeekNo,
    Object? tempSelectedFullSlotsWeekNo = _sentinel,
    String? selectedFullSlotsMonth,
    Object? selectedFullSlotsDates = _sentinel,
    String? appliedFullSlotsMode,
    Object? coaches = _sentinel,
  }) {
    return SelectedClubBookingState(
      isSingleSlot: isSingleSlot ?? this.isSingleSlot,
      isMultipleSlot: isMultipleSlot ?? this.isMultipleSlot,
      showCustomizeSlots: showCustomizeSlots ?? this.showCustomizeSlots,
      isNextActive: isNextActive ?? this.isNextActive,
      selectedFrequency: selectedFrequency ?? this.selectedFrequency,
      selectedDays: selectedDays ?? this.selectedDays,
      currentDate: currentDate ?? this.currentDate,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedSlotIndex: selectedSlotIndex == _sentinel
          ? this.selectedSlotIndex
          : selectedSlotIndex as int?,
      selectedCourt: selectedCourt == _sentinel
          ? this.selectedCourt
          : selectedCourt as String?,
      selectedSlotType: selectedSlotType == _sentinel
          ? this.selectedSlotType
          : selectedSlotType as String?,
      selectedSlot: selectedSlot == _sentinel
          ? this.selectedSlot
          : selectedSlot as String?,
      selectedTime: selectedTime == _sentinel
          ? this.selectedTime
          : selectedTime as String?,
      selectedPrivilegeSlots: selectedPrivilegeSlots ?? this.selectedPrivilegeSlots,
      selectedPrivilegeBundles: selectedPrivilegeBundles ?? this.selectedPrivilegeBundles,
      selectedGeneralSlots: selectedGeneralSlots ?? this.selectedGeneralSlots,
      selectedGeneralBundles: selectedGeneralBundles ?? this.selectedGeneralBundles,
      startDate: startDate == _sentinel ? this.startDate : startDate as DateTime?,
      endDate: endDate == _sentinel ? this.endDate : endDate as DateTime?,
      startTime: startTime == _sentinel ? this.startTime : startTime as TimeOfDay?,
      endTime: endTime == _sentinel ? this.endTime : endTime as TimeOfDay?,
      isFixedDates: isFixedDates ?? this.isFixedDates,
      isFixedDaysOfWeeks: isFixedDaysOfWeeks ?? this.isFixedDaysOfWeeks,
      selectedStartMonth: selectedStartMonth ?? this.selectedStartMonth,
      selectedEndMonth: selectedEndMonth ?? this.selectedEndMonth,
      selectedCourts: selectedCourts ?? this.selectedCourts,
      repeatType: repeatType ?? this.repeatType,
      bookingStatus: bookingStatus ?? this.bookingStatus,
      // slotsResponse: slotsResponse ?? this.slotsResponse,
      slotsResponse: slotsResponse == _sentinel
          ? this.slotsResponse
          : slotsResponse as ScheduleResponseModel?,
      selectedCourtIds: selectedCourtIds ?? this.selectedCourtIds,
      selectedMonthlyDates: selectedMonthlyDates ?? this.selectedMonthlyDates,
      monthlyWeekDays: monthlyWeekDays ?? this.monthlyWeekDays,
      errorMessage: errorMessage ?? this.errorMessage,
      selectedSummarySlots: selectedSummarySlots ?? this.selectedSummarySlots,
      selectedCoaches: selectedCoaches ?? this.selectedCoaches,
      apiCalendar: apiCalendar ?? this.apiCalendar,
      selectedFullSlotCourts: selectedFullSlotCourts ?? this.selectedFullSlotCourts,
      scrolledFromFullSlots: scrolledFromFullSlots ?? this.scrolledFromFullSlots,
      isFullSlotsMultiSelectMode:
          isFullSlotsMultiSelectMode ?? this.isFullSlotsMultiSelectMode,
      isFullSlotsWeekSelectMode:
          isFullSlotsWeekSelectMode ?? this.isFullSlotsWeekSelectMode,
      isFullSlotsMonthSelectMode:
          isFullSlotsMonthSelectMode ?? this.isFullSlotsMonthSelectMode,
      pageMonth: pageMonth ?? this.pageMonth,
      calendarAction: calendarAction ?? this.calendarAction,
      apiCalendarPagination: apiCalendarPagination ?? this.apiCalendarPagination,
      selectedFullSlotsWeekNo: selectedFullSlotsWeekNo ?? this.selectedFullSlotsWeekNo,
      tempSelectedFullSlotsWeekNo: tempSelectedFullSlotsWeekNo == _sentinel
          ? this.tempSelectedFullSlotsWeekNo
          : tempSelectedFullSlotsWeekNo as String?,
      selectedFullSlotsMonth: selectedFullSlotsMonth ?? this.selectedFullSlotsMonth,
      selectedFullSlotsDates: selectedFullSlotsDates == _sentinel
          ? this.selectedFullSlotsDates
          : selectedFullSlotsDates as String?,
      appliedFullSlotsMode: appliedFullSlotsMode ?? this.appliedFullSlotsMode,
      coaches: coaches == _sentinel ? this.coaches : coaches as List<CoachCardData>?,
    );
  }
}

class SelectedClubBookingController extends StateNotifier<SelectedClubBookingState> {
  SelectedClubBookingController(DateTime initialDate)
    : super(SelectedClubBookingState.initial(initialDate));

  // void toggleSingleSlot() {
  //   state = state.copyWith(
  //     isSingleSlot: true,
  //     isMultipleSlot: false,
  //     showCustomizeSlots: false,
  //   );
  // }

  // void toggleMultipleSlot() {
  //   state = state.copyWith(
  //     isSingleSlot: false,
  //     isMultipleSlot: true,
  //     showCustomizeSlots: true,
  //   );
  // }

  void toggleSingleSlot() {
    state = state.copyWith(
      isSingleSlot: true,
      isMultipleSlot: false,

      // clear multiple slot selections
      selectedSummarySlots: {},
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
      showCustomizeSlots: false,
      coaches: null,
    );
  }

  void toggleMultipleSlot() {
    state = state.copyWith(
      isSingleSlot: false,
      isMultipleSlot: true,

      // clear single slot/full slot selections
      selectedFullSlotCourts: {},
      selectedSlotType: null,
      selectedCourt: null,
      selectedSlot: null,
      selectedTime: null,
      selectedPrivilegeSlots: {},
      selectedPrivilegeBundles: {},
      selectedGeneralBundles: {},
      selectedMonthlyDates: {},

      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
      showCustomizeSlots: true,
      coaches: null,
    );
  }

  void updateCurrentDate(DateTime date) {
    state = state.copyWith(currentDate: date);
  }

  void goToNextMonth() {
    // pageMonth 0 = current month. Max 5 next presses allowed (pageMonth 1..5).
    if (state.pageMonth >= 5) return;

    final newPageMonth = state.pageMonth + 1;
    final now = DateTime.now();
    state = state.copyWith(
      currentDate: DateTime(now.year, now.month + newPageMonth),
      calendarAction: 'next',
      pageMonth: newPageMonth,
    );
  }

  void goToPrevMonth() {
    // Cannot go below pageMonth 0 (current month).
    if (state.pageMonth <= 0) return;

    final newPageMonth = state.pageMonth - 1;
    final now = DateTime.now();
    state = state.copyWith(
      currentDate: DateTime(now.year, now.month + newPageMonth),
      calendarAction: 'prev',
      pageMonth: newPageMonth,
    );
  }

  void updateSelectedDate(DateTime date) {
    final sundayOffset = date.weekday % 7;
    final sunday = date.subtract(Duration(days: sundayOffset));
    final wednesday = sunday.add(const Duration(days: 3));
    final dayOfYear = wednesday.difference(DateTime(wednesday.year, 1, 1)).inDays + 1;
    final weekNo = ((dayOfYear - wednesday.weekday + 10) / 7).floor();

    state = SelectedClubBookingState(
      isSingleSlot: state.isSingleSlot,
      isMultipleSlot: state.isMultipleSlot,
      showCustomizeSlots: state.showCustomizeSlots,
      isNextActive: false,
      selectedFrequency: state.selectedFrequency,
      selectedDays: state.selectedDays,
      currentDate: state.currentDate,
      selectedDate: date,
      selectedSlotIndex: null,
      selectedCourt: null,
      selectedSlotType: null,
      selectedSlot: null,
      selectedTime: null,
      selectedPrivilegeSlots: const {},
      selectedPrivilegeBundles: const {},
      selectedGeneralSlots: const {},
      selectedGeneralBundles: const {},
      selectedFullSlotCourts: const {},
      startDate: state.startDate,
      endDate: state.endDate,
      startTime: state.startTime,
      endTime: state.endTime,
      isFixedDates: state.isFixedDates,
      isFixedDaysOfWeeks: state.isFixedDaysOfWeeks,
      selectedStartMonth: state.selectedStartMonth,
      selectedEndMonth: state.selectedEndMonth,
      selectedCourts: state.selectedCourts,
      repeatType: state.repeatType,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
      selectedCourtIds: state.selectedCourtIds,
      selectedMonthlyDates: {date},
      monthlyWeekDays: state.monthlyWeekDays,
      errorMessage: null,
      selectedSummarySlots: const {},
      selectedCoaches: const {},
      apiCalendar: state.apiCalendar,
      scrolledFromFullSlots: state.scrolledFromFullSlots,
      isFullSlotsMultiSelectMode: state.isFullSlotsMultiSelectMode,
      isFullSlotsWeekSelectMode: state.isFullSlotsWeekSelectMode,
      isFullSlotsMonthSelectMode: state.isFullSlotsMonthSelectMode,
      pageMonth: state.pageMonth,
      calendarAction: state.calendarAction,
      apiCalendarPagination: state.apiCalendarPagination,
      selectedFullSlotsWeekNo: weekNo.toString(),
      tempSelectedFullSlotsWeekNo: weekNo.toString(),
      selectedFullSlotsMonth: DateFormat('yyyy-MM').format(date),
      selectedFullSlotsDates: null,
      appliedFullSlotsMode: 'none',
      coaches: state.coaches,
    );
  }

  void updateFullSlotsMultiSelectMode(bool value) {
    state = state.copyWith(
      isFullSlotsMultiSelectMode: value,
      isFullSlotsWeekSelectMode: false,
      isFullSlotsMonthSelectMode: false,
      selectedMonthlyDates: value ? {state.selectedDate} : state.selectedMonthlyDates,
      appliedFullSlotsMode: value ? 'date' : state.appliedFullSlotsMode,
    );
  }

  void updateFullSlotsWeekSelectMode(bool value) {
    state = state.copyWith(
      isFullSlotsWeekSelectMode: value,
      isFullSlotsMultiSelectMode: false,
      isFullSlotsMonthSelectMode: false,
      selectedMonthlyDates: (value && state.appliedFullSlotsMode != 'week')
          ? const {}
          : state.selectedMonthlyDates,
      appliedFullSlotsMode: value ? 'none' : state.appliedFullSlotsMode,
    );
  }

  void updateFullSlotsMonthSelectMode(bool value) {
    state = state.copyWith(
      isFullSlotsMonthSelectMode: value,
      isFullSlotsMultiSelectMode: false,
      isFullSlotsWeekSelectMode: false,
      selectedMonthlyDates: (value && state.appliedFullSlotsMode != 'month')
          ? const {}
          : state.selectedMonthlyDates,
      appliedFullSlotsMode: value ? 'none' : state.appliedFullSlotsMode,
    );
  }

  void clearAppliedFullSlotsMode() {
    state = state.copyWith(
      appliedFullSlotsMode: 'none',
      selectedMonthlyDates: const {},
      selectedFullSlotsDates: null,
    );
  }

  void updateSelectedFullSlotsMonth(String? value) {
    state = state.copyWith(selectedFullSlotsMonth: value);
  }

  void setAppliedFullSlotsMode(String mode) {
    state = state.copyWith(appliedFullSlotsMode: mode);
  }

  void setSelectedFullSlotsDates(String? dates) {
    state = state.copyWith(selectedFullSlotsDates: dates);
  }

  void updateTempSelectedFullSlotsWeekNo(String? weekNo) {
    state = state.copyWith(tempSelectedFullSlotsWeekNo: weekNo);
  }

  void applySelectedFullSlotsWeekNo() {
    if (state.tempSelectedFullSlotsWeekNo != null) {
      state = state.copyWith(
        selectedFullSlotsWeekNo: state.tempSelectedFullSlotsWeekNo!,
      );
    }
  }

  void toggleFullSlotsWeek(
    DateTime date, {
    required void Function(String message) onValidationError,
  }) {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

    final sundayOffset = date.weekday % 7;
    final rowSunday = date.subtract(Duration(days: sundayOffset));

    final List<DateTime> rowDates = List.generate(
      7,
      (i) => rowSunday.add(Duration(days: i)),
    );

    final currentMonth = state.currentDate.month;
    final currentYear = state.currentDate.year;

    final bool hasInvalidMonth = rowDates.any(
      (d) => d.month != currentMonth || d.year != currentYear,
    );
    if (hasInvalidMonth) {
      onValidationError('Please select the valid week slot.');
      return;
    }

    final bool hasPastDates = rowDates.any((d) => d.isBefore(today));
    if (hasPastDates) {
      onValidationError('Please select the valid week slot.');
      return;
    }

    final newDates = Set<DateTime>.from(state.selectedMonthlyDates);
    final bool allSelected = rowDates.every((d) => newDates.contains(d));
    if (allSelected) {
      for (final d in rowDates) {
        newDates.remove(d);
      }
    } else {
      for (final d in rowDates) {
        newDates.add(d);
      }
    }

    state = state.copyWith(
      selectedMonthlyDates: newDates,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void toggleFullSlotsMonth(DateTime date) {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final currentMonth = state.currentDate.month;
    final currentYear = state.currentDate.year;

    final lastDayOfMonth = DateTime(currentYear, currentMonth + 1, 0).day;
    final List<DateTime> monthDates = List.generate(
      lastDayOfMonth,
      (i) => DateTime(currentYear, currentMonth, i + 1),
    );

    final validDates = monthDates.where((d) => !d.isBefore(today)).toList();

    final newDates = Set<DateTime>.from(state.selectedMonthlyDates);
    final bool allSelected = validDates.every((d) => newDates.contains(d));

    if (allSelected) {
      for (final d in validDates) {
        newDates.remove(d);
      }
    } else {
      for (final d in validDates) {
        newDates.add(d);
      }
    }

    state = state.copyWith(
      selectedMonthlyDates: newDates,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void setSelectedMonthlyDates(Set<DateTime> dates) {
    state = state.copyWith(
      selectedMonthlyDates: Set<DateTime>.from(dates),
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void updateScrolledFromFullSlots(bool value) {
    state = state.copyWith(scrolledFromFullSlots: value);
  }

  void updateFrequency(String frequency) {
    state = state.copyWith(selectedFrequency: frequency);
  }

  void updateDay(int index, bool value) {
    final newDays = List<bool>.from(state.selectedDays);
    newDays[index] = value;
    state = state.copyWith(
      selectedDays: newDays,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void _logSlotSelection({
    required String sectionLabel,
    required bool isSelecting,
    required String court,
    required String slotKey,
    required String time,
    required String slotType,
    required Map<String, bool> updatedSlots,
  }) {
    final groupedByCourt = <String, List<String>>{};
    for (final entry in updatedSlots.entries) {
      if (entry.value) {
        final underscoreIndex = entry.key.indexOf('_');
        if (underscoreIndex != -1 && underscoreIndex + 1 < entry.key.length) {
          final cNo = entry.key.substring(0, underscoreIndex);
          final slotTime = entry.key.substring(underscoreIndex + 1);
          groupedByCourt.putIfAbsent('Court $cNo', () => []).add(slotTime);
        }
      }
    }

    debugPrint('==================================================');
    debugPrint('🎯 [$sectionLabel SINGLE SLOT (30-Min) ${isSelecting ? "SELECTED" : "DESELECTED"}]');
    debugPrint('Mode: SINGLE SLOT (30-Min)');
    debugPrint('Date: ${DateFormat('yyyy-MM-dd').format(state.selectedDate)}');
    debugPrint('Court: $court');
    debugPrint('Slot Identity (Key): $slotKey');
    debugPrint('Slot Timing: $time');
    debugPrint('Slot Type: $slotType');
    debugPrint('Discount Mode: Single Slot Rate (override=${SlotDiscountConfig.singleSlotDiscountPercent ?? "API default"})');
    debugPrint('--------------------------------------------------');
    debugPrint('All Selected $sectionLabel Single Slots: $groupedByCourt');
    debugPrint('Total Active Single Slots: ${updatedSlots.values.where((v) => v).length}');
    debugPrint('==================================================');
  }

  void updatePrivilegeSlot(
    String slotKey,
    bool isSelected,
    String court,
    String time,
    String slotType,
  ) {
    final newSlots = Map<String, bool>.from(state.selectedPrivilegeSlots);
    if (state.isSingleSlot && !isSelected) {
      newSlots.clear();
    }
    final isSelecting = !isSelected;
    newSlots[slotKey] = isSelecting;

    _logSlotSelection(
      sectionLabel: 'PRIVILEGE',
      isSelecting: isSelecting,
      court: court,
      slotKey: slotKey,
      time: time,
      slotType: slotType,
      updatedSlots: newSlots,
    );

    if (!isSelected) {
      state = state.copyWith(
        selectedPrivilegeSlots: newSlots,
        selectedFullSlotCourts: state.isSingleSlot ? {} : state.selectedFullSlotCourts,
        selectedCourt: court,
        selectedSlotType: slotType,
        selectedSlot: slotKey,
        selectedTime: time,
      );
    } else if (state.selectedSlot == slotKey) {
      state = state.copyWith(
        selectedPrivilegeSlots: newSlots,
        selectedCourt: null,
        selectedSlotType: null,
        selectedSlot: null,
        selectedTime: null,
      );
    } else {
      state = state.copyWith(selectedPrivilegeSlots: newSlots);
    }
  }

  void updateGeneralSlot(
    String slotKey,
    bool isSelected,
    String court,
    String time,
    String slotType,
  ) {
    final newSlots = Map<String, bool>.from(state.selectedGeneralSlots);
    final isSelecting = !isSelected;
    newSlots[slotKey] = isSelecting;

    _logSlotSelection(
      sectionLabel: 'GENERAL',
      isSelecting: isSelecting,
      court: court,
      slotKey: slotKey,
      time: time,
      slotType: slotType,
      updatedSlots: newSlots,
    );

    if (!isSelected) {
      state = state.copyWith(
        selectedGeneralSlots: newSlots,
        selectedCourt: court,
        selectedSlotType: slotType,
        selectedSlot: slotKey,
        selectedTime: time,
      );
    } else if (state.selectedSlot == slotKey) {
      state = state.copyWith(
        selectedGeneralSlots: newSlots,
        selectedCourt: null,
        selectedSlotType: null,
        selectedSlot: null,
        selectedTime: null,
      );
    } else {
      state = state.copyWith(selectedGeneralSlots: newSlots);
    }
  }

  void updateFullSlot(String court, String slotType) {
    if (state.selectedSlotType != null && state.selectedSlotType != slotType) {
      return;
    }

    final previousSlotType = state.selectedSlotType;
    final updatedCourts = Set<String>.from(state.selectedFullSlotCourts);
    String? newSlotType = state.selectedSlotType;

    if (updatedCourts.contains(court)) {
      updatedCourts.remove(court);
      if (updatedCourts.isEmpty) {
        newSlotType = null;
      }
    } else {
      updatedCourts.add(court);
      newSlotType = slotType;
    }

    final shouldClearCoaches =
        previousSlotType != null &&
        newSlotType != null &&
        previousSlotType != newSlotType;

    state = state.copyWith(
      selectedFullSlotCourts: updatedCourts,
      selectedSlotType: newSlotType,
      selectedCourt: updatedCourts.isEmpty ? null : court,
      selectedCoaches: shouldClearCoaches ? {} : state.selectedCoaches,
    );
  }

  void clearFullSlotsSelection() {
    state = state.copyWith(
      selectedFullSlotCourts: const {},
      selectedSlotType: null,
      selectedCourt: null,
    );
  }

  void resetBookingState(DateTime initialDate) {
    state = SelectedClubBookingState.initial(initialDate);
  }

  void setNextActive(bool active) {
    state = state.copyWith(isNextActive: active);
  }

  void updateStartDate(DateTime date) {
    state = state.copyWith(
      startDate: date,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void updateEndDate(DateTime date) {
    state = state.copyWith(
      endDate: date,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void updateStartTime(TimeOfDay time) {
    state = state.copyWith(
      startTime: time,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void updateEndTime(TimeOfDay time) {
    state = state.copyWith(
      endTime: time,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void updateRepeatType(RepeatType type) {
    state = state.copyWith(
      repeatType: type,
      selectedFrequency: type == RepeatType.daily
          ? 'Every Day'
          : type == RepeatType.weekly
          ? 'Every Week'
          : 'Every Month',
      selectedDays: type == RepeatType.daily
          ? List.generate(7, (_) => true)
          : type == RepeatType.weekly
          ? List.generate(7, (index) => index == (state.selectedDate.weekday % 7))
          : state.selectedDays,
      startDate: null,
      endDate: null,
      startTime: null,
      endTime: null,
      selectedStartMonth: '',
      selectedEndMonth: '',
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void toggleCourtSelection(int courtId) {
    // Single selection logic: if already selected, deselect it. Otherwise, select only this one.
    final newIds = state.selectedCourtIds.contains(courtId) ? <int>{} : <int>{courtId};
    state = state.copyWith(
      selectedCourtIds: newIds,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void setBookingStatus(
    BookingStatus status, {
    ScheduleResponseModel? response,
    List<CoachCardData>? coaches,
    String? error,
  }) {
    state = state.copyWith(
      bookingStatus: status,
      slotsResponse: response,
      coaches: coaches,
      errorMessage: error,
    );
  }

  void toggleFixedDates(bool value) {
    state = state.copyWith(
      isFixedDates: value,
      isFixedDaysOfWeeks: !value,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void toggleFixedDaysOfWeeks(bool value) {
    state = state.copyWith(
      isFixedDaysOfWeeks: value,
      isFixedDates: !value,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void toggleMonthlyDate(DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final newDates = Set<DateTime>.from(state.selectedMonthlyDates);
    if (newDates.contains(normalizedDate)) {
      newDates.remove(normalizedDate);
    } else {
      newDates.add(normalizedDate);
    }
    state = state.copyWith(
      selectedMonthlyDates: newDates,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void updateMonthlyMonths({String? start, String? end}) {
    state = state.copyWith(
      selectedStartMonth: start,
      selectedEndMonth: end,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void toggleMonthlyWeekDay(int weekIndex, int dayIndex) {
    final newList = List<List<bool>>.from(
      state.monthlyWeekDaysList.map((week) => List<bool>.from(week)),
    );
    newList[weekIndex][dayIndex] = !newList[weekIndex][dayIndex];
    state = state.copyWith(
      monthlyWeekDays: newList,
      bookingStatus: BookingStatus.initial,
      slotsResponse: null,
    );
  }

  void toggleSummarySlot(String slotKey) {
    final updated = Set<String>.from(state.selectedSummarySlots);
    if (updated.contains(slotKey)) {
      updated.remove(slotKey);
    } else {
      updated.add(slotKey);
    }
    state = state.copyWith(selectedSummarySlots: updated);
  }

  void toggleCoach(String coachKey, bool isSelected) {
    final updated = Map<String, bool>.from(state.selectedCoaches);

    if (isSelected) {
      updated[coachKey] = true;
    } else {
      updated[coachKey] = false;
    }

    state = state.copyWith(selectedCoaches: updated);
  }

  void toggleFullSlotCoach(String coachKey, bool isSelected) {
    final updated = Map<String, bool>.from(state.selectedCoaches);

    if (isSelected) {
      updated[coachKey] = true;
    } else {
      updated[coachKey] = false;
    }

    updated.forEach((key, value) {
      debugPrint('   $key => $value');
    });

    state = state.copyWith(selectedCoaches: updated);

    debugPrint('🎯 FINAL MAP => $updated');

    debugPrint('═══════════════════════════════════');
  }

  void updateSelectedCoaches(Map<String, bool> selectedCoaches) {
    state = state.copyWith(selectedCoaches: Map<String, bool>.from(selectedCoaches));
  }

  // void toggleCoach(String coachName, bool isSelected) {
  //   // For single selection: clear everything and only set the new one if isSelected is true
  //   final updated = <String, bool>{};
  //   if (isSelected) {
  //     updated[coachName] = true;
  //   }
  //   state = state.copyWith(selectedCoaches: updated);
  // }

  void updateGeneralBundle(
    String courtLabel,
    String courtNoIdentifier,
    SlotBundleModel bundle,
    String slotType,
  ) {
    if (bundle.isBothNotAvailable) {
      debugPrint('🚫 [GENERAL BUNDLE SKIPPED] Cannot select bundle ${bundle.slotTimes} - Both slots are not available');
      return;
    }

    final newBundles = Map<String, bool>.from(state.selectedGeneralBundles);
    final bundleKey = bundle.uniqueKey;

    final bool isCurrentlySelected = newBundles[bundleKey] ?? false;
    final bool isSelecting = !isCurrentlySelected;
    
    newBundles[bundleKey] = isSelecting;

    debugPrint('==================================================');
    debugPrint('🎯 [GENERAL BUNDLE BAR (1-Hour) ${isSelecting ? "SELECTED" : "DESELECTED"}]');
    debugPrint('Mode: BUNDLE BAR (1-Hour)');
    debugPrint('Date: ${DateFormat('yyyy-MM-dd').format(state.selectedDate)}');
    debugPrint('Court: $courtLabel ($courtNoIdentifier)');
    debugPrint('Bundle Key: $bundleKey');
    debugPrint('Bundle Range: ${bundle.slotTimes.join(" & ")}');
    debugPrint('Discount Mode: 1-Hour Bundle Rate (${bundle.discount.toStringAsFixed(1)}%, override=${SlotDiscountConfig.oneHourBundleDiscountPercent ?? "API default"})');
    debugPrint('--------------------------------------------------');
    debugPrint('📋 SLOT SELECTION STATUS BREAKDOWN:');
    
    final slotsToCheck = [
      if (bundle.firstSlot != null) bundle.firstSlot!,
      if (bundle.secondSlot != null) bundle.secondSlot!,
    ];
    for (final s in slotsToCheck) {
      final slotTime = s.slot ?? '';
      final status = s.status;
      final statusText = s.statusText ?? (s.isAvailableSlot ? 'available' : (s.isWaitlistedSlot ? 'waiting_listed' : 'not_available'));
      if (s.isNotAvailableSlot) {
        debugPrint('  ❌ Slot: $slotTime | Status: $status ($statusText) -> NOT SELECTED (Excluded from selected slots payload due to not_available status)');
      } else if (s.isWaitlistedSlot) {
        debugPrint('  ⚠️ Slot: $slotTime | Status: $status ($statusText) -> ${isSelecting ? "SELECTED" : "DESELECTED"} (Included as waitlisted slot)');
      } else {
        debugPrint('  ✅ Slot: $slotTime | Status: $status ($statusText) -> ${isSelecting ? "SELECTED" : "DESELECTED"} (Included as available slot)');
      }
    }
    debugPrint('--------------------------------------------------');
    debugPrint('📦 Active Selectable Slots in this bundle: ${bundle.selectableSlotTimes.join(", ")}');
    debugPrint('💰 Bundle Display Amount: USD ${bundle.discountedPrice} (Original: USD ${bundle.price}, Discount: ${bundle.discount.toStringAsFixed(0)}%)');

    final groupedByCourt = <String, List<String>>{};
    for (var entry in newBundles.entries) {
      if (entry.value) {
        final parts = entry.key.split('_');
        if (parts.length >= 2) {
          final cNo = parts[0];
          final time = parts[1];
          groupedByCourt.putIfAbsent('Court $cNo', () => []).add(time);
        }
      }
    }

    debugPrint('All Selected General Bundle Keys: $groupedByCourt');
    debugPrint('Total Active General Bundles: ${newBundles.values.where((v) => v).length}');
    debugPrint('Total Active General Single Slots: ${state.selectedGeneralSlots.values.where((v) => v).length}');
    debugPrint('==================================================');

    if (isSelecting) {
      final targetTime = bundle.selectableSlotTimes.isNotEmpty
          ? bundle.selectableSlotTimes.last
          : bundle.slotTimes.last;
      state = state.copyWith(
        selectedGeneralBundles: newBundles,
        selectedCourt: courtLabel,
        selectedSlotType: slotType,
        selectedSlot: '${courtNoIdentifier}_$targetTime',
        selectedTime: targetTime,
      );
    } else {
      state = state.copyWith(
        selectedGeneralBundles: newBundles,
        selectedCourt: null,
        selectedSlotType: null,
        selectedSlot: null,
        selectedTime: null,
      );
    }
  }

  void updatePrivilegeBundle(
    String courtLabel,
    String courtNoIdentifier,
    SlotBundleModel bundle,
    String slotType,
  ) {
    if (bundle.isBothNotAvailable) {
      debugPrint('🚫 [PRIVILEGE BUNDLE SKIPPED] Cannot select bundle ${bundle.slotTimes} - Both slots are not available');
      return;
    }

    final newBundles = Map<String, bool>.from(state.selectedPrivilegeBundles);
    final bundleKey = bundle.uniqueKey;

    final bool isCurrentlySelected = newBundles[bundleKey] ?? false;
    final bool isSelecting = !isCurrentlySelected;
    
    newBundles[bundleKey] = isSelecting;

    debugPrint('==================================================');
    debugPrint('🎯 [PRIVILEGE BUNDLE BAR (1-Hour) ${isSelecting ? "SELECTED" : "DESELECTED"}]');
    debugPrint('Mode: BUNDLE BAR (1-Hour)');
    debugPrint('Date: ${DateFormat('yyyy-MM-dd').format(state.selectedDate)}');
    debugPrint('Court: $courtLabel ($courtNoIdentifier)');
    debugPrint('Bundle Key: $bundleKey');
    debugPrint('Bundle Range: ${bundle.slotTimes.join(" & ")}');
    debugPrint('Discount Mode: 1-Hour Bundle Rate (${bundle.discount.toStringAsFixed(1)}%, override=${SlotDiscountConfig.oneHourBundleDiscountPercent ?? "API default"})');
    debugPrint('--------------------------------------------------');
    debugPrint('📋 SLOT SELECTION STATUS BREAKDOWN:');
    
    final slotsToCheck = [
      if (bundle.firstSlot != null) bundle.firstSlot!,
      if (bundle.secondSlot != null) bundle.secondSlot!,
    ];
    for (final s in slotsToCheck) {
      final slotTime = s.slot ?? '';
      final status = s.status;
      final statusText = s.statusText ?? (s.isAvailableSlot ? 'available' : (s.isWaitlistedSlot ? 'waiting_listed' : 'not_available'));
      if (s.isNotAvailableSlot) {
        debugPrint('  ❌ Slot: $slotTime | Status: $status ($statusText) -> NOT SELECTED (Excluded from selected slots payload due to not_available status)');
      } else if (s.isWaitlistedSlot) {
        debugPrint('  ⚠️ Slot: $slotTime | Status: $status ($statusText) -> ${isSelecting ? "SELECTED" : "DESELECTED"} (Included as waitlisted slot)');
      } else {
        debugPrint('  ✅ Slot: $slotTime | Status: $status ($statusText) -> ${isSelecting ? "SELECTED" : "DESELECTED"} (Included as available slot)');
      }
    }
    debugPrint('--------------------------------------------------');
    debugPrint('📦 Active Selectable Slots in this bundle: ${bundle.selectableSlotTimes.join(", ")}');
    debugPrint('💰 Bundle Display Amount: USD ${bundle.discountedPrice} (Original: USD ${bundle.price}, Discount: ${bundle.discount.toStringAsFixed(0)}%)');

    final groupedByCourt = <String, List<String>>{};
    for (var entry in newBundles.entries) {
      if (entry.value) {
        final parts = entry.key.split('_');
        if (parts.length >= 2) {
          final cNo = parts[0];
          final time = parts[1];
          groupedByCourt.putIfAbsent('Court $cNo', () => []).add(time);
        }
      }
    }

    debugPrint('All Selected Privilege Bundle Keys: $groupedByCourt');
    debugPrint('Total Active Privilege Bundles: ${newBundles.values.where((v) => v).length}');
    debugPrint('Total Active Privilege Single Slots: ${state.selectedPrivilegeSlots.values.where((v) => v).length}');
    debugPrint('==================================================');

    if (isSelecting) {
      final targetTime = bundle.selectableSlotTimes.isNotEmpty
          ? bundle.selectableSlotTimes.last
          : bundle.slotTimes.last;
      state = state.copyWith(
        selectedPrivilegeBundles: newBundles,
        selectedCourt: courtLabel,
        selectedSlotType: slotType,
        selectedSlot: '${courtNoIdentifier}_$targetTime',
        selectedTime: targetTime,
      );
    } else {
      state = state.copyWith(
        selectedPrivilegeBundles: newBundles,
        selectedCourt: null,
        selectedSlotType: null,
        selectedSlot: null,
        selectedTime: null,
      );
    }
  }

  void updateApiCalendar(List<dynamic>? calendar, {CalendarPaginationModel? pagination}) {
    if (calendar != null) {
      if (state.apiCalendar == null) {
        state = state.copyWith(apiCalendar: calendar, apiCalendarPagination: pagination);
      } else {
        // Merge by date to preserve previously loaded colors for other dates
        final Map<String, dynamic> mergedMap = {};

        for (var item in state.apiCalendar!) {
          final dateStr = item is Map ? item['date'] : item.date;
          if (dateStr != null) mergedMap[dateStr] = item;
        }

        for (var item in calendar) {
          final dateStr = item is Map ? item['date'] : item.date;
          if (dateStr != null) mergedMap[dateStr] = item;
        }

        state = state.copyWith(
          apiCalendar: mergedMap.values.toList(),
          apiCalendarPagination: pagination ?? state.apiCalendarPagination,
        );
      }
    }
  }
}

final selectedClubBookingControllerProvider = StateNotifierProvider.autoDispose
    .family<SelectedClubBookingController, SelectedClubBookingState, DateTime>((
      ref,
      initialDate,
    ) {
      return SelectedClubBookingController(initialDate);
    });

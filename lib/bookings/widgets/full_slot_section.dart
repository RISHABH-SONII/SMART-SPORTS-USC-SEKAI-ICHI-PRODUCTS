import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smart_sports/bookings/models/full_slots_response_model.dart';
import 'package:smart_sports/bookings/models/schedule_response_model.dart';
import 'package:smart_sports/bookings/widgets/common_slot_widgets.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/utils/extensions.dart';

class FullSlotsSection extends StatelessWidget {
  final List<CourtModel> courts;
  final List<CourtFullSlotsModel>? fullSlotsData;
  final Set<String> selectedFullSlotCourts;
  final bool isEnabled;
  final String? selectedSlotType;
  final bool isMonthCalendarModeActive;
  final bool isWeekCalendarModeActive;
  final bool isDateCalendarModeActive;
  final String appliedFullSlotsMode;
  final void Function(String court, String slotType) onFullSlotSelected;
  final VoidCallback? onSelectMonthFromCalendar;
  final VoidCallback? onSelectWeeksFromCalendar;
  final VoidCallback? onSelectDatesFromCalendar;
  final bool showDiscountUpgradeButton;
  final VoidCallback? onDiscountUpgradeTap;

  const FullSlotsSection({
    super.key,
    required this.courts,
    this.fullSlotsData,
    required this.selectedFullSlotCourts,
    this.isEnabled = true,
    required this.selectedSlotType,
    this.isMonthCalendarModeActive = false,
    this.isWeekCalendarModeActive = false,
    this.isDateCalendarModeActive = false,
    this.appliedFullSlotsMode = 'none',
    required this.onFullSlotSelected,
    this.onSelectMonthFromCalendar,
    this.onSelectWeeksFromCalendar,
    this.onSelectDatesFromCalendar,
    this.showDiscountUpgradeButton = false,
    this.onDiscountUpgradeTap,
  });

  double _getBookingPercentage(FullSlotsCategoryModel? category) {
    if (category == null || category.noOfSlots == null || category.noOfSlots == 0) {
      return 0;
    }
    return (category.bookedNoOfSlots ?? 0) / category.noOfSlots! * 100;
  }

  num _getDiscountedPrice(FullSlotsCategoryModel? category) {
    if (category == null) return 0;
    final price = category.price ?? 0;
    final discount = category.discount ?? 0;
    return price - (price * discount / 100);
  }

  List<FullSlotItemModel> _flattenSlotGroups(List<FullSlotsCategoryModel>? groups) {
    final result = <FullSlotItemModel>[];
    for (final group in groups ?? const <FullSlotsCategoryModel>[]) {
      result.addAll(group.slots ?? const <FullSlotItemModel>[]);
      result.addAll(_flattenSlotGroups(group.days));
    }
    return result;
  }

  List<FullSlotItemModel> _getInnerSlots(FullSlotsCategoryModel? category) {
    if (category == null) return <FullSlotItemModel>[];
    final result = <FullSlotItemModel>[];
    if (category.slots != null) {
      result.addAll(category.slots!);
    }
    result.addAll(_flattenSlotGroups(category.days));
    return result;
  }

  int _getAvailableCount(FullSlotsCategoryModel? category) {
    return _getInnerSlots(category).where((slot) {
      return slot.isAvailable == true && slot.isBooked != true && slot.isReserved != true;
    }).length;
  }

  int _getUnavailableCount(FullSlotsCategoryModel? category) {
    if (category == null) return 0;

    // Prefer top-level summary fields (always populated by API)
    final total = category.noOfSlots ?? 0;
    final available = category.availableNoOfSlots ?? 0;
    if (total > 0) return total - available;

    // Fallback: count from flattened inner slots
    final all = _getInnerSlots(category);
    final availableCount = _getAvailableCount(category);
    return all.length - availableCount;
  }

  int _getStatus(FullSlotsCategoryModel? category) {
    if (category == null) return 2;

    // Prefer top-level summary fields (always populated by API)
    final total = category.noOfSlots ?? 0;
    final available = category.availableNoOfSlots ?? 0;
    if (total > 0) {
      if (available >= total) return 0; // fully available
      if (available == 0) return 2; // not available
      return 3; // rushing (partial)
    }

    // Fallback: derive from flattened inner slots
    final all = _getInnerSlots(category);
    if (all.isEmpty) return 2;
    final availableCount = _getAvailableCount(category);
    if (availableCount == all.length) return 0;
    if (availableCount == 0) return 2;
    return 3;
  }

  String _getStatusText(FullSlotsCategoryModel? category) {
    final status = _getStatus(category);
    if (status == 0) return AppStrings.available;
    if (status == 1) return 'Wait Listed';
    if (status == 3) return AppStrings.rushing;
    if (status == 4) return 'Blocked';
    return AppStrings.notAvailable;
  }

  FullSlotsCategoryModel? _aggregateCategory(List<FullSlotsCategoryModel>? categories) {
    if (categories == null || categories.isEmpty) return null;
    if (categories.length == 1) return categories.first;

    int totalNoOfSlots = 0;
    int totalAvailableNoOfSlots = 0;
    int totalBookedNoOfSlots = 0;
    num totalPrice = 0;
    num totalDiscount = 0;
    num totalOriginalDiscount = 0;
    final List<FullSlotItemModel> allSlots = [];

    for (final cat in categories) {
      totalNoOfSlots += cat.noOfSlots ?? 0;
      totalAvailableNoOfSlots += cat.availableNoOfSlots ?? 0;
      totalBookedNoOfSlots += cat.bookedNoOfSlots ?? 0;
      totalPrice += cat.price ?? 0;
      totalDiscount += cat.discount ?? 0;
      totalOriginalDiscount += cat.originalDiscount ?? 0;
      if (cat.slots != null) {
        allSlots.addAll(cat.slots!);
      }
    }

    return FullSlotsCategoryModel(
      noOfSlots: totalNoOfSlots,
      availableNoOfSlots: totalAvailableNoOfSlots,
      bookedNoOfSlots: totalBookedNoOfSlots,
      price: totalPrice,
      discount: categories.isNotEmpty ? (totalDiscount / categories.length).round() : 0,
      originalDiscount: categories.isNotEmpty
          ? (totalOriginalDiscount / categories.length).round()
          : 0,
      slots: allSlots,
    );
  }

  bool _isDisabledBySelectedSlotType(String slotType) {
    return (selectedSlotType != null && selectedSlotType != slotType) || !isEnabled;
  }

  bool _isDisabledByCalendarMode(String slotType) {
    if (isMonthCalendarModeActive || appliedFullSlotsMode == 'month') {
      return slotType != AppStrings.wholeMonth;
    }
    if (isWeekCalendarModeActive || appliedFullSlotsMode == 'week') {
      return slotType != AppStrings.fullWeek;
    }
    if (isDateCalendarModeActive || appliedFullSlotsMode == 'date') {
      return slotType != AppStrings.fullDay;
    }
    return false;
  }

  bool _isCurrentMonth(FullSlotsCategoryModel? category) {
    if (category == null || category.monthStart == null) return false;
    final parsed = DateTime.tryParse(category.monthStart!);
    if (parsed == null) return false;
    final now = DateTime.now();
    return parsed.year == now.year && parsed.month == now.month;
  }

  bool _isCurrentOrPastWeek(FullSlotsCategoryModel? category) {
    if (category == null || category.weekStart == null) return false;
    final parsed = DateTime.tryParse(category.weekStart!);
    if (parsed == null) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Find the Monday of the current week
    final int currentWeekday = today.weekday; // 1 = Monday, 7 = Sunday
    final DateTime currentWeekStart = today.subtract(Duration(days: currentWeekday - 1));

    final parsedWeekStart = DateTime(parsed.year, parsed.month, parsed.day);
    return !parsedWeekStart.isAfter(currentWeekStart);
  }

  bool _isSlotCardDisabled(String slotType, [FullSlotsCategoryModel? category]) {
    final disabledByMode =
        _isDisabledBySelectedSlotType(slotType) || _isDisabledByCalendarMode(slotType);
    if (disabledByMode) return true;
    if (slotType == AppStrings.fullWeek && appliedFullSlotsMode != 'week') {
      return true;
    }
    if (slotType == AppStrings.wholeMonth && category != null) {
      return _isCurrentMonth(category);
    }
    if (slotType == AppStrings.fullWeek && category != null) {
      return _isCurrentOrPastWeek(category);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showDiscountUpgradeButton) ...[
          Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  'Upgrade To Avail Discounts',
                  style: GoogleFonts.poppins(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                SizedBox(width: 8.w),
                InkWell(
                  onTap: onDiscountUpgradeTap,
                  borderRadius: BorderRadius.circular(24.r),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryNavy,
                      borderRadius: BorderRadius.circular(24.r),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.black.withValues(alpha: 0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      'Upgrade',
                      style: GoogleFonts.poppins(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        Opacity(
          opacity: isEnabled ? 1.0 : 0.5,
          child: AbsorbPointer(
            absorbing: !isEnabled,
            child: Container(
          padding: EdgeInsets.all(12.r),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            gradient: isEnabled
                ? const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFFFFF), Color(0xFFBED4E3), Color(0xFF97BAD6)],
                  )
                : null,
            color: isEnabled ? null : Colors.grey.shade100,
            border: Border.all(color: isEnabled ? Colors.white : Colors.grey.shade300),
            boxShadow: isEnabled
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 0),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.fullSlots,
                style: GoogleFonts.montserrat(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  letterSpacing: 0,
                  color: AppTheme.slotSectionTitle,
                ),
              ),
              SizedBox(height: 10.h),
              _buildNoticeBar(),
              SizedBox(height: 16.h),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTableHeader(),
                    SizedBox(height: 8.h),
                    ..._buildCourtRows(context),
                    SizedBox(height: 12.h),
                    _buildCalendarSelectionButtons(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
      ],
    );
  }

  /// Builds one row per court.
  ///
  /// **Primary path** – when the schedule gave us a courts list, match each
  /// [CourtModel] against [fullSlotsData] by `courtId` or `courtNo`.
  ///
  /// **Fallback path** – when `courts` is empty (e.g. the schedule call is
  /// still in-flight), render directly from [fullSlotsData] using a 1-based
  /// index as the display court number so the section never stays blank.
  List<Widget> _buildCourtRows(BuildContext context) {
    final data = fullSlotsData ?? const <CourtFullSlotsModel>[];
    if (data.isEmpty) return const [];

    // ── Primary path ────────────────────────────────────────────────────────
    if (courts.isNotEmpty) {
      final rows = <Widget>[];
      for (final court in courts) {
        // Try to find matching full-slot data for this court.
        CourtFullSlotsModel? fullSlots;
        for (final c in data) {
          final idMatch = court.id != null && c.courtId != null && c.courtId == court.id;
          final noMatch =
              court.courtNo != null &&
              c.courtNo != null &&
              c.courtNo.toString() == court.courtNo.toString();
          if (idMatch || noMatch) {
            fullSlots = c;
            break;
          }
        }

        if (fullSlots == null) continue; // no data for this court – skip row

        final String? actualCourtNo = court.courtNo ?? fullSlots.courtNo;
        final String? actualCourtName = court.courtName;

        final String courtLabel =
            (actualCourtNo != null &&
                actualCourtNo.toString().isNotEmpty &&
                actualCourtNo.toString() != '0')
            ? (int.tryParse(actualCourtNo.toString()) != null
                  ? '${AppStrings.courtLabel} $actualCourtNo'
                  : actualCourtNo.toString().toTitleCase())
            : (actualCourtName != null &&
                  actualCourtName.isNotEmpty &&
                  actualCourtName != '0')
            ? actualCourtName.toTitleCase()
            : '${AppStrings.courtLabel} ${court.id ?? fullSlots.courtId}';
        final dynamic courtNo = court.courtNo ?? (courts.indexOf(court) + 1);
        rows.add(_buildCourtRow(context, fullSlots, courtNo, courtLabel));
      }

      // If every court failed to match (ID mismatch between APIs), fall through
      // to the index-based fallback so we still show something.
      if (rows.isNotEmpty) return rows;
    }

    // ── Fallback path: index-based ───────────────────────────────────────────
    return (fullSlotsData ?? []).asMap().entries.map((entry) {
      final idx = entry.key;
      final fullSlots = entry.value;

      CourtModel? court;
      for (final c in courts) {
        if (c.id == fullSlots.courtId || c.courtNo?.toString() == fullSlots.courtNo) {
          court = c;
          break;
        }
      }
      final String? actualCourtNo = court?.courtNo ?? fullSlots.courtNo;
      final String? actualCourtName = court?.courtName;

      final String courtLabel =
          (actualCourtNo != null &&
              actualCourtNo.toString().isNotEmpty &&
              actualCourtNo.toString() != '0')
          ? (int.tryParse(actualCourtNo.toString()) != null
                ? '${AppStrings.courtLabel} $actualCourtNo'
                : actualCourtNo.toString().toTitleCase())
          : (actualCourtName != null &&
                actualCourtName.isNotEmpty &&
                actualCourtName != '0')
          ? actualCourtName.toTitleCase()
          : '${AppStrings.courtLabel} ${court?.id ?? fullSlots.courtId ?? (idx + 1)}';
      final dynamic courtNoDyn = fullSlots.courtNo ?? court?.courtNo ?? (idx + 1);

      return _buildCourtRow(context, fullSlots, courtNoDyn, courtLabel);
    }).toList();
  }

  void _handleSlotCardTap(
    BuildContext context, {
    required String selectionLabel,
    required String slotType,
    required FullSlotsCategoryModel? category,
  }) {
    final status = _getStatus(category);
    final isSelected = selectedFullSlotCourts.contains(selectionLabel) &&
        selectedSlotType == slotType;

    // Prevent selection if status is Not Available
    if (!isSelected && (category == null || status == 2)) {
      debugPrint('==================================================');
      debugPrint('🚫 [FULL SLOT CARD TAPPED - NOT SELECTABLE]');
      debugPrint('Court: $selectionLabel | Slot Type: $slotType');
      debugPrint('Reason: Slot is not available for booking');
      debugPrint('Status: $status (${_getStatusText(category)}) -> NOT SELECTABLE');
      debugPrint('Notice: Please try to select the Available or waitlisted slot this one is not available for booking');
      debugPrint('==================================================');

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please try to select the Available or waitlisted slot this one is not available for booking',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 12.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: AppTheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8.r),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
      return;
    }

    onFullSlotSelected(selectionLabel, slotType);
  }

  Widget _buildCourtRow(
    BuildContext context,
    CourtFullSlotsModel fullSlots,
    dynamic courtNo, [
    String? courtLabelStr,
  ]) {
    final fullMonth = _aggregateCategory(fullSlots.fullMonth);
    final fullWeek = _aggregateCategory(fullSlots.fullWeek);
    final fullDay = _aggregateCategory(fullSlots.fullDay);

    final selectionLabel = courtLabelStr ?? '${AppStrings.courtLabel} $courtNo';

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          CourtRowLabel(courtNo: courtNo, courtLabelStr: courtLabelStr, width: 50),
          SizedBox(
            width: 100.w,
            child: fullMonth != null
                ? BaseSlotCard(
                    status: _getStatus(fullMonth),
                    statusText: _getStatusText(fullMonth),
                    price: fullMonth.price ?? 0,
                    discountedPrice: _getDiscountedPrice(fullMonth),
                    discount: fullMonth.discount ?? 0,
                    originalDiscount: fullMonth.originalDiscount,
                    currency: fullSlots.branchCurrency,
                    isSelected:
                        selectedFullSlotCourts.contains(selectionLabel) &&
                        selectedSlotType == AppStrings.wholeMonth,
                    isDisabled: _isSlotCardDisabled(AppStrings.wholeMonth, fullMonth),
                    onTap: () => _handleSlotCardTap(
                      context,
                      selectionLabel: selectionLabel,
                      slotType: AppStrings.wholeMonth,
                      category: fullMonth,
                    ),
                  )
                : const SizedBox(),
          ),
          SizedBox(
            width: 100.w,
            child: fullWeek != null
                ? BaseSlotCard(
                    status: _getStatus(fullWeek),
                    statusText: _getStatusText(fullWeek),
                    price: fullWeek.price ?? 0,
                    discountedPrice: _getDiscountedPrice(fullWeek),
                    discount: fullWeek.discount ?? 0,
                    originalDiscount: fullWeek.originalDiscount,
                    currency: fullSlots.branchCurrency,
                    isSelected:
                        selectedFullSlotCourts.contains(selectionLabel) &&
                        selectedSlotType == AppStrings.fullWeek,
                    isDisabled: _isSlotCardDisabled(AppStrings.fullWeek, fullWeek),
                    onTap: () => _handleSlotCardTap(
                      context,
                      selectionLabel: selectionLabel,
                      slotType: AppStrings.fullWeek,
                      category: fullWeek,
                    ),
                  )
                : const SizedBox(),
          ),
          SizedBox(
            width: 100.w,
            child: fullDay != null
                ? BaseSlotCard(
                    status: _getStatus(fullDay),
                    statusText: _getStatusText(fullDay),
                    price: fullDay.price ?? 0,
                    discountedPrice: _getDiscountedPrice(fullDay),
                    discount: fullDay.discount ?? 0,
                    originalDiscount: fullDay.originalDiscount,
                    currency: fullSlots.branchCurrency,
                    isSelected:
                        selectedFullSlotCourts.contains(selectionLabel) &&
                        selectedSlotType == AppStrings.fullDay,
                    isDisabled: _isSlotCardDisabled(AppStrings.fullDay, fullDay),
                    onTap: () => _handleSlotCardTap(
                      context,
                      selectionLabel: selectionLabel,
                      slotType: AppStrings.fullDay,
                      category: fullDay,
                    ),
                  )
                : const SizedBox(),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarSelectionButtons() {
    return Row(
      children: [
        SizedBox(width: 60.w),
        _buildCalendarButton(
          AppStrings.selectMonthFromCalendar,
          80.w,
          onTap: onSelectMonthFromCalendar,
        ),
        SizedBox(width: 20.w),
        _buildCalendarButton(
          AppStrings.selectWeeksFromCalendar,
          80.w,
          onTap: onSelectWeeksFromCalendar,
        ),
        SizedBox(width: 20.w),
        _buildCalendarButton(
          AppStrings.selectDatesFromCalendar,
          80.w,
          onTap: onSelectDatesFromCalendar,
        ),
      ],
    );
  }

  Widget _buildCalendarButton(String text, double width, {VoidCallback? onTap}) {
    return SizedBox(
      width: width,
      child: Center(
        child: SizedBox(
          width: 92.w,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF22284F), Color(0xFF2C3F52)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              border: Border.all(color: Colors.white, width: 0.5),
              borderRadius: BorderRadius.circular(8.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 0),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(8.r),
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 4.w),
                  child: Text(
                    text,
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
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNoticeBar() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(10.r),
      decoration: BoxDecoration(
        color: const Color(0xFF343A40),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        'Select Available Slots to Make your Court Booking.\n\nYou can select the “Waitlisted” slots in waiting. If the booking get canceled your slot will be confirmed',
        textAlign: TextAlign.center,
        style: GoogleFonts.poppins(
          color: Colors.white,
          fontSize: 9.sp,
          fontWeight: FontWeight.w400,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildTableHeader() {
    return Row(
      children: [
        SizedBox(width: 52.w),
        SizedBox(
          width: 100.w,
          child: Text(
            AppStrings.wholeMonth,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        SizedBox(
          width: 100.w,
          child: Text(
            AppStrings.fullWeek,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        SizedBox(
          width: 100.w,
          child: Text(
            AppStrings.fullDay,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
        ),
      ],
    );
  }
}

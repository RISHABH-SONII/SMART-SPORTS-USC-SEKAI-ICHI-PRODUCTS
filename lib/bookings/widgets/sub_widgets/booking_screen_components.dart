import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:smart_sports/bookings/controllers/booking_controller.dart';
import 'package:smart_sports/bookings/models/full_slots_response_model.dart';
import 'package:smart_sports/bookings/models/schedule_response_model.dart'
    as schedule_models
    show CoachModel;
import 'package:smart_sports/bookings/models/schedule_response_model.dart'
    hide CoachModel;
import 'package:smart_sports/bookings/models/repeated_slots_response_model.dart'
    show RepeatedCoachDataModel;
import 'package:smart_sports/bookings/widgets/common_slot_widgets.dart';
import 'package:smart_sports/bookings/widgets/general_slot_section.dart';
import 'package:smart_sports/bookings/widgets/priviledge_slots_section.dart';
import 'package:smart_sports/core/theme/app_theme.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/extensions.dart';

String _formatTime(String time) {
  String firstPart = time.contains('-')
      ? time.split('-')[0].trim()
      : time.trim();
  if (firstPart.length == 4) {
    return '${firstPart.substring(0, 2)}:${firstPart.substring(2)}';
  }
  return firstPart;
}

String _formatDateKey(DateTime date) {
  return DateFormat('yyyy-MM-dd').format(date);
}

String _buildCoachSelectionKey({
  required DateTime date,
  required String slotTitle,
  required String coachName,
}) {
  return '${_formatDateKey(date)}|$slotTitle|$coachName';
}

List<FullSlotItemModel> _flattenSlotGroups(
  List<FullSlotsCategoryModel>? groups,
) {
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

FullSlotsCategoryModel? _aggregateCategory(
  List<FullSlotsCategoryModel>? categories,
) {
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
    totalOriginalDiscount += cat.originalDiscount ?? cat.discount ?? 0;
    if (cat.slots != null) {
      allSlots.addAll(cat.slots!);
    }
  }

  return FullSlotsCategoryModel(
    noOfSlots: totalNoOfSlots,
    availableNoOfSlots: totalAvailableNoOfSlots,
    bookedNoOfSlots: totalBookedNoOfSlots,
    price: totalPrice,
    discount: categories.isNotEmpty
        ? (totalDiscount / categories.length).round()
        : 0,
    originalDiscount: categories.isNotEmpty
        ? (totalOriginalDiscount / categories.length).round()
        : 0,
    slots: allSlots,
  );
}

FullSlotsCategoryModel? _getSelectedCategory(
  CourtFullSlotsModel? courtData,
  String? selectedSlotType,
) {
  if (selectedSlotType == AppStrings.fullDay) {
    return _aggregateCategory(courtData?.fullDay);
  }
  if (selectedSlotType == AppStrings.fullWeek) {
    return _aggregateCategory(courtData?.fullWeek);
  }
  if (selectedSlotType == AppStrings.wholeMonth) {
    return _aggregateCategory(courtData?.fullMonth);
  }
  return null;
}

List<CoachModel> _getUniqueCoaches(FullSlotsCategoryModel? category) {
  if (category == null) return [];
  final map = <int, CoachModel>{};

  // 1. Add coaches from category level (if any)
  for (final coach in category.coaches ?? []) {
    final coachId = _getCoachIdentity(coach);
    if (coachId != null) {
      map[coachId] = coach;
    }
  }

  // 2. Add coaches from slot level (if any)
  final allSlots = _getInnerSlots(category);
  for (final slot in allSlots) {
    final isSlotAvailable =
        slot.isAvailable == true &&
        slot.isBooked != true &&
        slot.isReserved != true;
    if (!isSlotAvailable) continue;

    for (final coach in slot.coaches ?? []) {
      final coachId = _getCoachIdentity(coach);
      if (coachId != null) {
        map[coachId] = coach;
      }
    }
  }

  return map.values.toList();
}

int? _getCoachIdentity(CoachModel coach) => coach.coachId ?? coach.userId;

List<CoachModel> _getCommonCoachesAcrossFullSlotTimes(
  FullSlotsCategoryModel? category,
) {
  if (category == null) return [];

  final allSlots = _getInnerSlots(category)
      .where((slot) => (slot.slotTime ?? '').trim().isNotEmpty)
      .where(
        (slot) =>
            slot.isAvailable == true &&
            slot.isBooked != true &&
            slot.isReserved != true,
      )
      .toList();

  if (allSlots.isEmpty) return [];

  Map<int, CoachModel>? commonCoachMap;

  for (final slot in allSlots) {
    final slotCoachMap = <int, CoachModel>{};
    for (final coach in slot.coaches ?? const <CoachModel>[]) {
      final coachId = _getCoachIdentity(coach);
      if (coachId != null) {
        slotCoachMap[coachId] = coach;
      }
    }

    if (commonCoachMap == null) {
      commonCoachMap = Map<int, CoachModel>.from(slotCoachMap);
      continue;
    }

    commonCoachMap.removeWhere(
      (coachId, _) => !slotCoachMap.containsKey(coachId),
    );

    if (commonCoachMap.isEmpty) {
      return [];
    }
  }

  return commonCoachMap?.values.toList() ?? [];
}

int _getAvailableCount(FullSlotsCategoryModel? category) {
  if (category == null) return 0;
  final available = category.availableNoOfSlots ?? 0;
  if (available > 0) return available;
  return _getInnerSlots(category).where((slot) {
    return slot.isAvailable == true &&
        slot.isBooked != true &&
        slot.isReserved != true;
  }).length;
}

int _getTotalCount(FullSlotsCategoryModel? category) {
  if (category == null) return 0;
  final total = category.noOfSlots ?? 0;
  if (total > 0) return total;
  return _getInnerSlots(category).length;
}

int _getUnavailableCount(FullSlotsCategoryModel? category) {
  if (category == null) return 0;
  final total = _getTotalCount(category);
  final available = _getAvailableCount(category);
  return total - available;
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

num _getDiscountedPrice(FullSlotsCategoryModel? category) {
  if (category == null) return 0;
  final price = category.price ?? 0;
  final discount = category.discount ?? 0;
  return price - (price * discount / 100);
}

class FrequencyTabs extends StatelessWidget {
  final RepeatType selectedType;
  final Function(RepeatType) onTypeSelected;

  const FrequencyTabs({
    super.key,
    required this.selectedType,
    required this.onTypeSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 8.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: RepeatType.values.map((type) {
          final isSelected = selectedType == type;
          final label = type == RepeatType.daily
              ? AppStrings.everyDay
              : type == RepeatType.weekly
              ? AppStrings.everyWeek
              : AppStrings.everyMonth;

          return Expanded(
            child: GestureDetector(
              onTap: () => onTypeSelected(type),
              child: Container(
                margin: EdgeInsets.symmetric(
                  horizontal: type == RepeatType.weekly ? 8.w : 0,
                ),
                padding: EdgeInsets.symmetric(vertical: 10.h),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF26324A)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(24.r),
                  border: isSelected
                      ? null
                      : Border.all(color: Colors.white, width: 1.5),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize:
                        11.sp, // Reduced font size to match design perfectly
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white : Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class DayPickerWidget extends StatelessWidget {
  final List<String> weekDays;
  final List<bool> selectedDays;
  final Function(int, bool) onDayToggle;

  const DayPickerWidget({
    super.key,
    required this.weekDays,
    required this.selectedDays,
    required this.onDayToggle,
  });

  @override
  Widget build(BuildContext context) {
    Widget buildDayCheckbox(int index, String day) {
      final isSelected = selectedDays[index];
      return GestureDetector(
        onTap: () => onDayToggle(index, !isSelected),
        behavior: HitTestBehavior.opaque,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 14.r, // Reduced from 16.r
              height: 14.r,
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF26324A)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(4.r),
                border: Border.all(
                  color: isSelected ? const Color(0xFF26324A) : Colors.black87,
                  width: 1.2,
                ),
              ),
              alignment: Alignment.center,
              child: isSelected
                  ? Icon(Icons.check, size: 10.r, color: Colors.white)
                  : null,
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                day,
                style: GoogleFonts.poppins(
                  fontSize: 11.sp, // Reduced font size
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 12.h),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Strictly force 3 items per row to ensure enough space as requested
          final crossAxisCount = 3;
          final spacing = 8.w;
          final itemWidth =
              (constraints.maxWidth - (crossAxisCount - 1) * spacing) /
              crossAxisCount;

          return Wrap(
            spacing: spacing,
            runSpacing: 16.h,
            children: weekDays.asMap().entries.map((e) {
              return SizedBox(
                width: itemWidth,
                child: buildDayCheckbox(e.key, e.value),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}

class CourtPickerWidget extends StatelessWidget {
  final List<CourtModel> courts;
  final Set<int> selectedCourtIds;
  final Function(int) onCourtToggle;

  const CourtPickerWidget({
    super.key,
    required this.courts,
    required this.selectedCourtIds,
    required this.onCourtToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select Courts',
          style: GoogleFonts.poppins(
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        SizedBox(height: 12.h),
        Wrap(
          spacing: 12.w,
          runSpacing: 8.h,
          children: courts.map((court) {
            final courtId = court.id;
            final isSelected =
                courtId != null && selectedCourtIds.contains(courtId);
            return GestureDetector(
              onTap: courtId == null ? null : () => onCourtToggle(courtId),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFE7F1FF) : Colors.white,
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF007BFF)
                        : Colors.grey.shade300,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSelected
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      size: 18.sp,
                      color: isSelected
                          ? const Color(0xFF007BFF)
                          : Colors.grey.shade400,
                    ),
                    SizedBox(width: 8.w),
                    Builder(
                      builder: (context) {
                        final name = court.courtName;
                        final hasRealName =
                            name != null &&
                            name.isNotEmpty &&
                            double.tryParse(name) == null;
                        return Text(
                          hasRealName
                              ? name
                              : '${AppStrings.courtLabel} ${court.courtNo ?? ''}',
                          style: GoogleFonts.poppins(
                            fontSize: 12.sp,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isSelected
                                ? const Color(0xFF007BFF)
                                : Colors.black87,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class SlotSelectionView extends StatelessWidget {
  final SelectedClubBookingState state;
  final SelectedClubBookingController controller;
  final List<CourtModel> courts;
  final List<CourtFullSlotsModel>? fullSlotsData;
  final bool canShowPrivilegeSlots;
  final bool showUpgradeButton;
  final VoidCallback? onUpgradeTap;
  final String? currency;

  const SlotSelectionView({
    super.key,
    required this.state,
    required this.controller,
    required this.courts,
    this.fullSlotsData,
    this.currency,
    this.canShowPrivilegeSlots = false,
    this.showUpgradeButton = true,
    this.onUpgradeTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isFullSlotSelected = state.selectedFullSlotCourts.isNotEmpty;
    final bool isMultiSelectActive =
        (state.isFullSlotsMultiSelectMode &&
            state.selectedMonthlyDates.length > 1) ||
        state.isFullSlotsWeekSelectMode ||
        state.isFullSlotsMonthSelectMode;

    final bool isEnabled = !isFullSlotSelected && !isMultiSelectActive;

    return Column(
      children: [
        if (canShowPrivilegeSlots) ...[
          PrivilegeSlotsSection(
            isEnabled: isEnabled,
            courts: courts,
            currency: currency,
            selectedPrivilegeSlots: state.selectedPrivilegeSlots,
            selectedPrivilegeBundles: state.selectedPrivilegeBundles,
            selectedSlot: state.selectedSlot,
            selectedDate: state.selectedDate,
            showUpgradeButton: showUpgradeButton,
            onUpgradeTap: onUpgradeTap,
            onPrivilegeSlotSelected:
                ({
                  required court,
                  required time,
                  required slotKey,
                  required isSelected,
                }) {
                  controller.updatePrivilegeSlot(
                    slotKey,
                    isSelected,
                    court,
                    time,
                    AppStrings.privilegeSlot,
                  );
                },
            onPrivilegeBundleSelected: (court, bundle) {
              final courtNoIdentifier = bundle.uniqueKey.split('_').first;
              final String courtLabel =
                  (court.courtNo != null &&
                      court.courtNo!.toString().isNotEmpty &&
                      court.courtNo!.toString() != '0')
                  ? (int.tryParse(court.courtNo!.toString()) != null
                        ? '${AppStrings.courtLabel} ${court.courtNo}'
                        : court.courtNo!.toString().toTitleCase())
                  : ((court.courtName != null &&
                            court.courtName!.isNotEmpty &&
                            court.courtName != '0')
                        ? court.courtName!.toTitleCase()
                        : '${AppStrings.courtLabel} $courtNoIdentifier');
              controller.updatePrivilegeBundle(
                courtLabel,
                courtNoIdentifier,
                bundle,
                AppStrings.privilegeSlot,
              );
            },
          ),
          SizedBox(height: 24.h),
        ],
        GeneralSlotsSection(
          isEnabled: isEnabled,
          courts: courts,
          currency: currency,
          selectedGeneralSlots: state.selectedGeneralSlots,
          selectedGeneralBundles: state.selectedGeneralBundles,
          selectedSlot: state.selectedSlot,
          selectedDate: state.selectedDate,
          onGeneralSlotSelected:
              ({
                required court,
                required time,
                required slotKey,
                required isSelected,
              }) {
                controller.updateGeneralSlot(
                  slotKey,
                  isSelected,
                  court,
                  time,
                  AppStrings.generalSlot,
                );
              },
          onGeneralBundleSelected: (court, bundle) {
            final courtNoIdentifier = bundle.uniqueKey.split('_').first;
            final String courtLabel =
                (court.courtNo != null &&
                    court.courtNo!.toString().isNotEmpty &&
                    court.courtNo!.toString() != '0')
                ? (int.tryParse(court.courtNo!.toString()) != null
                      ? '${AppStrings.courtLabel} ${court.courtNo}'
                      : court.courtNo!.toString().toTitleCase())
                : ((court.courtName != null &&
                          court.courtName!.isNotEmpty &&
                          court.courtName != '0')
                      ? court.courtName!.toTitleCase()
                      : '${AppStrings.courtLabel} $courtNoIdentifier');
            controller.updateGeneralBundle(
              courtLabel,
              courtNoIdentifier,
              bundle,
              AppStrings.generalSlot,
            );
          },
        ),
      ],
    );
  }
}

class SelectedSlotsSection extends ConsumerStatefulWidget {
  final SelectedClubBookingState state;
  final SelectedClubBookingController controller;
  final List<CourtModel> courts;
  final bool isExpanded;
  final List<CourtFullSlotsModel>? fullSlotsData;

  const SelectedSlotsSection({
    super.key,
    required this.state,
    required this.controller,
    required this.courts,
    this.isExpanded = false,
    this.fullSlotsData,
  });

  @override
  ConsumerState<SelectedSlotsSection> createState() =>
      _SelectedSlotsSectionState();
}

class _SelectedSlotsSectionState extends ConsumerState<SelectedSlotsSection> {
  String? _lastBundleDefaultSignature;

  List<String> _getCoachNamesForSlot(BookingSlotModel slot) {
    return (slot.coaches ?? [])
        .map<String>(
          (schedule_models.CoachModel coach) => coach.coachName?.trim() ?? '',
        )
        .where((String name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  List<String> _getCommonCoachNamesForSlots(List<BookingSlotModel> slots) {
    if (slots.isEmpty) return [];

    final commonCoachNames = <String>[..._getCoachNamesForSlot(slots.first)];
    if (commonCoachNames.isEmpty) return [];

    for (final slot in slots.skip(1)) {
      final slotCoachNames = _getCoachNamesForSlot(slot).toSet();
      commonCoachNames.removeWhere((name) => !slotCoachNames.contains(name));
      if (commonCoachNames.isEmpty) {
        return [];
      }
    }

    return commonCoachNames;
  }

  void _applyBundleDefaultCoachSelection({
    required String courtIdentifier,
    required DateTime displayDate,
    required List<String> sortedTimes,
    required List<BookingSlotModel> slotsForTimes,
  }) {
    final commonCoachNames = _getCommonCoachNamesForSlots(slotsForTimes);
    final defaultCoachName = commonCoachNames.isNotEmpty
        ? commonCoachNames.first
        : '';
    final signature =
        '${_formatDateKey(displayDate)}|$courtIdentifier|${sortedTimes.join(",")}|$defaultCoachName';

    if (_lastBundleDefaultSignature == signature) {
      return;
    }

    _lastBundleDefaultSignature = signature;

    if (defaultCoachName.isEmpty || sortedTimes.isEmpty) {
      return;
    }

    final updatedSelections = Map<String, bool>.from(
      widget.state.selectedCoaches,
    );
    bool hasChanges = false;

    for (final slot in slotsForTimes) {
      final time = slot.slot;
      if (time == null || time.isEmpty) continue;

      final selectionKey =
          '${AppStrings.courtLabel} $courtIdentifier | ${_formatDateKey(displayDate)} | $time';

      final slotHasExistingSelection = _getCoachNamesForSlot(slot).any((name) {
        final key = _buildCoachSelectionKey(
          date: displayDate,
          slotTitle: selectionKey,
          coachName: name,
        );
        return widget.state.selectedCoaches.containsKey(key);
      });

      if (slotHasExistingSelection) {
        continue;
      }

      final coachKey = _buildCoachSelectionKey(
        date: displayDate,
        slotTitle: selectionKey,
        coachName: defaultCoachName,
      );

      if (updatedSelections[coachKey] != true) {
        updatedSelections[coachKey] = true;
        hasChanges = true;
      }
    }

    if (!hasChanges) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.updateSelectedCoaches(updatedSelections);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final bool isBundleMode = state.hasGeneralOrPrivilegeSelection;
    final bool isMultipleMode = state.isMultipleSlot;

    if (isMultipleMode) {
      final Map<int, String> courtNames = {};
      final responseSchedules =
          state.slotsResponse?.schedules ?? const <ScheduleModel>[];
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
                '${AppStrings.courtLabel} ${hasRealName ? name : (c.courtNo ?? courtId)}';
          }
        }
      }
      for (final c in widget.courts) {
        final courtId = c.id;
        if (courtId != null && !courtNames.containsKey(courtId)) {
          final name = c.courtName;
          final hasRealName =
              name != null &&
              name.isNotEmpty &&
              double.tryParse(name) == null;
          courtNames[courtId] =
              '${AppStrings.courtLabel} ${hasRealName ? name : (c.courtNo ?? courtId)}';
        }
      }

      return MultipleSlotSummaryView(
        slotsResponse: state.slotsResponse,
        courtNames: courtNames,
        onNext: () {},
        onCancel: () {},
        selectedSummarySlots: state.selectedSummarySlots,
        onToggle: widget.controller.toggleSummarySlot,
        canShowPrivilegeSlots: true,
        selectedCoaches: state.selectedCoaches,
        onCoachToggle: widget.controller.toggleCoach,
        selectedDate: state.selectedDate,
        isReviewMode: true,
      );
    }

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(
        horizontal: widget.isExpanded ? 6.w : 14.w,
        vertical: widget.isExpanded ? 2.h : 12.h,
      ),
      padding: EdgeInsets.symmetric(
        horizontal: 16.r,
        vertical: 20.r,
      ), // slightly increased vertical padding
      decoration: BoxDecoration(
        gradient: AppTheme.collapseArrowGradient,
        borderRadius: BorderRadius.circular(20.r), // larger border radius
        border: Border.all(color: Colors.white, width: 1.w),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06), // subtle shadow
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isBundleMode)
            ..._buildBundleSummary()
          else
            ..._buildFullSlotSummary(context),
        ],
      ),
    );
  }

  String? _resolveBranchCurrency() {
    final fullSlotsList = widget.fullSlotsData;
    if (fullSlotsList != null) {
      for (final fullSlots in fullSlotsList) {
        final c = fullSlots.branchCurrency?.trim();
        if (c != null && c.isNotEmpty) {
          return c;
        }
      }
    }
    final schedules = widget.state.slotsResponse?.schedules;
    if (schedules != null) {
      for (final schedule in schedules) {
        final c = schedule.branch?.currency?.trim();
        if (c != null && c.isNotEmpty) {
          return c;
        }
      }
    }
    return null;
  }

  List<Widget> _buildBundleSummary() {
    final state = widget.state;
    final displayDate = state.selectedDate;
    final branchCurrency = _resolveBranchCurrency();
    final Map<String, List<SlotBundleModel>> allBundles = {};
    final Map<String, List<SlotBundleModel>> courtGeneratedBundles = {};
    final Map<String, Set<String>> individualSlotTimesByCourt = {};
    final Map<String, CourtModel> courtModels = {};

    final allGenBundles = SlotBundleModel.generateBundles(
      courts: widget.courts,
      getSlots: getGeneralSlotsExcludingPrivilege,
      selectedBundlesMap: state.selectedGeneralBundles,
    );
    final allPrivBundles = SlotBundleModel.generateBundles(
      courts: widget.courts,
      getSlots: (c) => c.privilegeSlots ?? [],
      selectedBundlesMap: state.selectedPrivilegeBundles,
    );

    // Group selected bundles and individual slots by court
    for (int i = 0; i < widget.courts.length; i++) {
      final court = widget.courts[i];
      final selectedGen = (allGenBundles[i] ?? const <SlotBundleModel>[])
          .where((bundle) => bundle.isSelected)
          .toList();
      final selectedPriv = (allPrivBundles[i] ?? const <SlotBundleModel>[])
          .where((bundle) => bundle.isSelected)
          .toList();

      final allSelected = [...selectedGen, ...selectedPriv];
      final String courtIdentifier =
          (court.courtNo?.toString()) ??
          court.courtName ??
          court.id?.toString() ??
          i.toString();

      final individualTimes = <String>{};
      for (final slot in getGeneralSlotsExcludingPrivilege(court)) {
        final time = slot.slot;
        if (time != null &&
            time.isNotEmpty &&
            !slot.isNotAvailableSlot &&
            state.selectedGeneralSlots['${courtIdentifier}_$time'] == true) {
          individualTimes.add(time);
        }
      }
      for (final slot in court.privilegeSlots ?? const <BookingSlotModel>[]) {
        final time = slot.slot;
        if (time != null &&
            time.isNotEmpty &&
            !slot.isNotAvailableSlot &&
            state.selectedPrivilegeSlots['${courtIdentifier}_$time'] == true) {
          individualTimes.add(time);
        }
      }

      if (allSelected.isNotEmpty || individualTimes.isNotEmpty) {
        allBundles[courtIdentifier] = allSelected;
        courtGeneratedBundles[courtIdentifier] = [
          ...(allGenBundles[i] ?? const <SlotBundleModel>[]),
          ...(allPrivBundles[i] ?? const <SlotBundleModel>[]),
        ];
        individualSlotTimesByCourt[courtIdentifier] = individualTimes;
        courtModels[courtIdentifier] = court;
      }
    }

    if (allBundles.isEmpty) return [const SizedBox()];

    return [
      _buildDateDivider(displayDate),
      SizedBox(height: 16.h),
      ...allBundles.entries.map((
        MapEntry<String, List<SlotBundleModel>> entry,
      ) {
        final courtIdentifier = entry.key;
        final selectedBundles = entry.value;
        final courtModel = courtModels[courtIdentifier]!;

        final selectedGen = selectedBundles
            .where((b) => state.selectedGeneralBundles[b.uniqueKey] == true)
            .toList();
        final selectedPriv = selectedBundles
            .where((b) => state.selectedPrivilegeBundles[b.uniqueKey] == true)
            .toList();

        final allTimesSet = <String>{
          ...(individualSlotTimesByCourt[courtIdentifier] ?? const <String>{}),
        };

        void processBundles(
          List<SlotBundleModel> bundles,
          List<BookingSlotModel> slotsSource,
        ) {
          final sortedSlots = List<BookingSlotModel>.from(slotsSource)
            ..sort((a, b) => (a.slot ?? '').compareTo(b.slot ?? ''));

          for (final SlotBundleModel b in bundles) {
            final startIndex = sortedSlots.indexWhere(
              (s) => s.slot == b.startSlot,
            );
            if (startIndex != -1) {
              final first = sortedSlots[startIndex];
              if (!first.isNotAvailableSlot && (first.slot ?? '').isNotEmpty) {
                allTimesSet.add(first.slot!);
              }
              if (startIndex + 1 < sortedSlots.length) {
                final second = sortedSlots[startIndex + 1];
                if (!second.isNotAvailableSlot && (second.slot ?? '').isNotEmpty) {
                  allTimesSet.add(second.slot!);
                }
              }
            } else {
              for (final time in b.selectableSlotTimes) {
                allTimesSet.add(time);
              }
            }
          }
        }

        processBundles(
          selectedGen,
          getGeneralSlotsExcludingPrivilege(courtModel),
        );
        processBundles(selectedPriv, courtModel.privilegeSlots ?? []);

        final sortedTimes = allTimesSet.toList()..sort();
        final List<BookingSlotModel> slotsForTimes = sortedTimes
            .map<BookingSlotModel>(
              (time) => <BookingSlotModel>[
                ...(courtModel.generalSlots ?? []),
                ...(courtModel.privilegeSlots ?? []),
              ].firstWhere((s) => s.slot == time),
            )
            .toList(growable: false);

        _applyBundleDefaultCoachSelection(
          courtIdentifier: courtIdentifier,
          displayDate: displayDate,
          sortedTimes: sortedTimes,
          slotsForTimes: slotsForTimes,
        );

        final List<SlotBundleModel> displayBundles = selectedBundles.isNotEmpty
            ? selectedBundles
            : (courtGeneratedBundles[courtIdentifier] ??
                    const <SlotBundleModel>[])
                .where(
                  (b) =>
                      !b.isBothNotAvailable &&
                      b.slotTimes.isNotEmpty &&
                      b.slotTimes.every((t) => sortedTimes.contains(t)),
                )
                .toList();

        final bool hasTopBundle = displayBundles.any((b) => !b.isBottom);
        final bool hasBottomBundle = displayBundles.any((b) => b.isBottom);
        final double paddingTop = hasTopBundle ? 26.h : 4.h;
        final double paddingBottom = hasBottomBundle ? 32.h : 4.h;

        return Column(
          children: [
            // Bundle/Slot Section with Vertical Label
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    SizedBox(height: 22.h + paddingTop),
                    _buildVerticalLabel(
                      '${AppStrings.courtLabel} $courtIdentifier',
                    ),
                    SizedBox(height: paddingBottom - 2.h),
                    _buildVerticalLabel('Coach'),
                  ],
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Time Headers
                        Row(
                          children: [
                            SizedBox(height: 2.w),
                            ...sortedTimes.map(
                              (time) => Container(
                                width: 100.w,
                                alignment: Alignment.center,
                                child: Text(
                                  _formatTime(time),
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          height: 4.h,
                        ), // Replaced with 4.h to keep time text close to blue bar
                        // Bundle Bar Stack
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // Slot Cards
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: sortedTimes.map((time) {
                                final slot = slotsForTimes.firstWhere(
                                  (s) => s.slot == time,
                                );
                                final coachesList = (slot.coaches ?? [])
                                    .map<String>(
                                      (schedule_models.CoachModel coach) =>
                                          coach.coachName?.trim() ?? '',
                                    )
                                    .where((String name) => name.isNotEmpty)
                                    .toSet()
                                    .toList();

                                return SizedBox(
                                  width: 100.w,
                                  child: Column(
                                    children: [
                                      Padding(
                                        padding: EdgeInsets.only(
                                          top: paddingTop,
                                          bottom: paddingBottom,
                                        ),
                                        child: BaseSlotCard(
                                          status: slot.status ?? 2,
                                          statusText:
                                              (slot.statusText != null &&
                                                  slot.statusText!
                                                      .toLowerCase()
                                                      .contains('wait'))
                                              ? 'Wait Listed'
                                              : ((slot.status ?? 2) == 0
                                                    ? AppStrings.available
                                                    : ((slot.status ?? 2) == 1
                                                          ? 'Wait Listed'
                                                          : ((slot.status ??
                                                                        2) ==
                                                                    3
                                                                ? AppStrings
                                                                      .rushing
                                                                : ((slot.status ??
                                                                              2) ==
                                                                          4
                                                                      ? 'Blocked'
                                                                      : AppStrings
                                                                            .notAvailable)))),
                                          apiStatusText: slot.statusText,
                                          currency: branchCurrency,
                                          price: slot.price ?? 0,
                                          discountedPrice:
                                              slot.discountedPrice ?? 0,
                                          discount: slot.discount ?? 0,
                                          originalDiscount:
                                              slot.originalDiscount ??
                                              slot.discount ??
                                              0,
                                          isSelected: true,
                                          showSelectedBorder: true,
                                          isTapEnabled: false,
                                          height: 66.h,
                                        ),
                                      ),
                                      SizedBox(height: 8.h),
                                      // Coach Selector Section
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 4.w,
                                        ),
                                        child: CoachSelectorButton(
                                          state: state,
                                          controller: widget.controller,
                                          slotTitle: time,
                                          selectionKey:
                                              '${AppStrings.courtLabel} $courtIdentifier | ${_formatDateKey(displayDate)} | $time',
                                          displayLabel:
                                              '${AppStrings.courtLabel} $courtIdentifier | ${_formatTime(time)}',
                                          date: displayDate,
                                          coachNames: coachesList,
                                          enableDefaultSelection: false,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                            // Bundle Bars overlay
                            ...displayBundles.map((SlotBundleModel bundle) {
                              final visibleSlotsInBundle = bundle.slotTimes
                                  .where((t) => sortedTimes.contains(t))
                                  .toList();
                              if (visibleSlotsInBundle.isEmpty) {
                                return const SizedBox();
                              }
                              final startIndex = sortedTimes.indexOf(
                                visibleSlotsInBundle.first,
                              );
                              final count = visibleSlotsInBundle.length;
                              return Positioned(
                                top: bundle.isBottom
                                    ? (paddingTop + 72.h)
                                    : (paddingTop - 26.h),
                                left: (startIndex * 100.w) + 4.w,
                                width: (count * 100.w) - 8.w,
                                child: _buildSummaryBundleBar(
                                  bundle,
                                  currency: branchCurrency,
                                ),
                              );
                            }),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // SizedBox(height: 24.h),
          ],
        );
      }),
    ];
  }

  // List<Widget> _buildFullSlotSummary(BuildContext context) {
  //   final displayDates = state.selectedMonthlyDates.toList()..sort();
  //   final sortedCourts = state.selectedFullSlotCourts.toList()
  //     ..sort((a, b) {
  //       final aNum = int.tryParse(a.split(' ').last) ?? 0;
  //       final bNum = int.tryParse(b.split(' ').last) ?? 0;
  //       return aNum.compareTo(bNum);
  //     });
  //
  //   return displayDates.expand((date) {
  //     return [
  //       _buildDateDivider(date),
  //       SizedBox(height: 16.h),
  //       Padding(
  //         padding: EdgeInsets.symmetric(horizontal: 0.w),
  //         child: Wrap(
  //           spacing: 4.w,
  //           runSpacing: 2.h,
  //           children: sortedCourts.map((courtLabel) {
  //             CourtModel? courtModel;
  //             final parts = courtLabel.split(' ');
  //             if (parts.isNotEmpty) {
  //               final courtNoStr = parts.last;
  //               final courtNo = int.tryParse(courtNoStr);
  //               if (courtNo != null) {
  //                 for (final c in courts) {
  //                   if (c.courtNo == courtNo) {
  //                     courtModel = c;
  //                     break;
  //                   }
  //                 }
  //               }
  //             }
  //
  //             if (courtModel == null) {
  //               return const SizedBox();
  //             }
  //
  //             final fullSlots = fullSlotsData?['court_id_${courtModel.id}'];
  //             final category = _getSelectedCategory(fullSlots, state.selectedSlotType);
  //
  //             if (category == null) {
  //               return const SizedBox();
  //             }
  //
  //             final screenWidth = MediaQuery.of(context).size.width;
  //             final parentHorizontalPadding = 4.w; // Padding horizontal 2.w both sides
  //             final spacing = 12.w;
  //
  //             final cardWidth =
  //                 (screenWidth - 48.w - parentHorizontalPadding - spacing) / 2;
  //
  //             return SizedBox(
  //               width: cardWidth, // 2 cards per row
  //               child: _FullSlotCardAndCoachDropdown(
  //                 courtLabel: courtLabel,
  //                 courtModel: courtModel,
  //                 category: category,
  //                 state: state,
  //                 controller: controller,
  //                 date: date,
  //               ),
  //             );
  //           }).toList(),
  //         ),
  //       ),
  //       SizedBox(height: 24.h),
  //     ];
  //   }).toList();
  // }

  List<Widget> _buildFullSlotSummary(BuildContext context) {
    final state = widget.state;
    final bool showMonthDivider =
        state.selectedSlotType == AppStrings.wholeMonth;
    final List<DateTime> displayDates;

    if (showMonthDivider) {
      final monthMap = <String, DateTime>{};
      for (final date in state.selectedMonthlyDates) {
        final monthDate = DateTime(date.year, date.month);
        monthMap['${monthDate.year}-${monthDate.month}'] = monthDate;
      }
      displayDates = monthMap.values.toList()..sort();
    } else {
      displayDates = state.selectedMonthlyDates.toList()..sort();
    }

    final sortedCourts = state.selectedFullSlotCourts.toList()
      ..sort((a, b) {
        final aNum = int.tryParse(a.split(' ').last) ?? 0;
        final bNum = int.tryParse(b.split(' ').last) ?? 0;
        return aNum.compareTo(bNum);
      });

    return displayDates.expand((date) {
      return [
        _buildDateDivider(date, showMonthYear: showMonthDivider),
        SizedBox(height: 16.h),

        LayoutBuilder(
          builder: (context, constraints) {
            final spacing = 12.w;
            final cardWidth = (constraints.maxWidth - spacing) / 2;

            final cards = sortedCourts.map((courtLabel) {
              CourtModel? courtModel;

              final courtIdentifier = courtLabel.replaceFirst(
                '${AppStrings.courtLabel} ',
                '',
              );
              for (final c in widget.courts) {
                final cId =
                    (c.courtNo?.toString()) ?? c.courtName ?? c.id?.toString();
                if (cId?.toLowerCase() == courtIdentifier.toLowerCase()) {
                  courtModel = c;
                  break;
                }
              }

              if (courtModel == null) {
                return const SizedBox.shrink();
              }

              final fullSlots = (widget.fullSlotsData ?? []).firstWhere(
                (c) =>
                    c.courtId == courtModel!.id ||
                    c.courtNo.toString() == courtModel.courtNo.toString(),
                orElse: () => CourtFullSlotsModel(),
              );
              final category = _getSelectedCategory(
                fullSlots,
                state.selectedSlotType,
              );

              if (category == null) {
                return const SizedBox.shrink();
              }

              return SizedBox(
                width: cardWidth,
                child: _FullSlotCardAndCoachDropdown(
                  courtLabel: courtLabel,
                  courtModel: courtModel,
                  category: category,
                  currency: fullSlots.branchCurrency,
                  state: state,
                  controller: widget.controller,
                  date: date,
                ),
              );
            }).toList();

            return Wrap(spacing: spacing, runSpacing: 12.h, children: cards);
          },
        ),

        SizedBox(height: 24.h),
      ];
    }).toList();
  }

  Widget _buildVerticalLabel(String text, {double? height}) {
    return Container(
      width: 24.w,
      height: height ?? 60.h,
      alignment: Alignment.center,
      child: RotatedBox(
        quarterTurns: 3,
        child: Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 11.sp,
            fontWeight: FontWeight.w700,
            color: Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryBundleBar(SlotBundleModel bundle, {String? currency}) {
    // Determine if discount should apply using the same logic as the add booking screen
    // Note: The review section is not the court details screen, so isCourtDetails logic
    // acts the same as the add booking screen (just checking discount > 0 for bundle bars).
    final bool shouldApplyDiscount = bundle.discount > 0;
    final String displayCurrency =
        (currency != null && currency.isNotEmpty) ? currency : AppStrings.usd;

    return Container(
      height: 20.h, // Increased height slightly
      decoration: BoxDecoration(
        color: const Color(0xFF007BFF),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: Colors.white, width: 1.w),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$displayCurrency ',
            style: GoogleFonts.poppins(
              fontSize: 8.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          if (shouldApplyDiscount) ...[
            Text(
              '${bundle.price.toInt()}',
              style: GoogleFonts.poppins(
                fontSize: 8.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white.withOpacity(0.7),
                decoration: TextDecoration.lineThrough,
                decorationColor: Colors.white.withOpacity(0.7),
              ),
            ),
            SizedBox(width: 2.w),
            Text(
              '${bundle.discountedPrice.toInt()}',
              style: GoogleFonts.poppins(
                fontSize: 8.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 6.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 1.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4.r),
              ),
              child: Text(
                '${bundle.discount.toInt()}% Off',
                style: GoogleFonts.poppins(
                  fontSize: 7.sp,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF007BFF),
                ),
              ),
            ),
          ] else ...[
            Text(
              bundle.price.toStringAsFixed(1),
              style: GoogleFonts.poppins(
                fontSize: 8.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateDivider(DateTime date, {bool showMonthYear = false}) {
    final dateStr = showMonthYear
        ? DateFormat('MMMM yyyy').format(date)
        : DateFormat('EEE, MMMM d, y').format(date);

    return Row(
      children: [
        Expanded(child: Divider(color: Colors.grey.shade400)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 8.w),
          child: Text(
            dateStr,
            style: GoogleFonts.poppins(
              fontSize: 10.sp,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Expanded(child: Divider(color: Colors.grey.shade400)),
      ],
    );
  }
}

class _FullSlotCardAndCoachDropdown extends StatefulWidget {
  final String courtLabel;
  final CourtModel courtModel;
  final FullSlotsCategoryModel category;
  final String? currency;
  final SelectedClubBookingState state;
  final SelectedClubBookingController controller;
  final DateTime date;

  const _FullSlotCardAndCoachDropdown({
    required this.courtLabel,
    required this.courtModel,
    required this.category,
    this.currency,
    required this.state,
    required this.controller,
    required this.date,
  });

  @override
  State<_FullSlotCardAndCoachDropdown> createState() =>
      _FullSlotCardAndCoachDropdownState();
}

class _FullSlotCardAndCoachDropdownState
    extends State<_FullSlotCardAndCoachDropdown> {
  String? _lastDefaultCoachSelectionSignature;

  void _applyDefaultFullSlotCoachSelection(List<CoachModel> sharedCoaches) {
    final courtId = widget.courtModel.id;
    final selectedSlotType = widget.state.selectedSlotType ?? '';
    final defaultCoachId = sharedCoaches.isNotEmpty
        ? _getCoachIdentity(sharedCoaches.first)
        : null;
    final signature =
        '${_formatDateKey(widget.date)}|${courtId ?? 0}|$selectedSlotType|'
        '${defaultCoachId ?? 0}';

    if (_lastDefaultCoachSelectionSignature == signature) {
      return;
    }

    _lastDefaultCoachSelectionSignature = signature;

    if (courtId == null ||
        selectedSlotType.isEmpty ||
        sharedCoaches.isEmpty ||
        defaultCoachId == null) {
      return;
    }

    final hasExistingSelectionForDropdown = _getUniqueCoaches(widget.category)
        .any((coach) {
          final coachId = _getCoachIdentity(coach);
          if (coachId == null) return false;

          final key = _buildFullSlotCoachKey(
            date: widget.date,
            courtId: courtId,
            selectedSlotType: selectedSlotType,
            coachId: coachId,
          );
          return widget.state.selectedCoaches.containsKey(key);
        });

    if (hasExistingSelectionForDropdown) {
      return;
    }

    final updatedSelections = Map<String, bool>.from(
      widget.state.selectedCoaches,
    );
    final key = _buildFullSlotCoachKey(
      date: widget.date,
      courtId: courtId,
      selectedSlotType: selectedSlotType,
      coachId: defaultCoachId,
    );
    updatedSelections[key] = true;

    if (updatedSelections.length == widget.state.selectedCoaches.length) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.updateSelectedCoaches(updatedSelections);
    });
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final state = widget.state;
    final controller = widget.controller;
    final courtLabel = widget.courtLabel;

    final availableCount = _getAvailableCount(category);
    final unavailableCount = _getUnavailableCount(category);
    final status = _getStatus(category);
    final statusText = _getStatusText(category);

    final discountedPrice = _getDiscountedPrice(category);
    final uniqueCoaches = _getUniqueCoaches(category);
    final sharedCoaches = _getCommonCoachesAcrossFullSlotTimes(category);

    _applyDefaultFullSlotCoachSelection(sharedCoaches);

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '$courtLabel ${state.selectedSlotType}',
                      style: GoogleFonts.poppins(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF212529),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    BaseSlotCard(
                      status: status,
                      statusText: statusText,
                      price: category.price ?? 0,
                      discountedPrice: discountedPrice,
                      discount: category.discount ?? 0,
                      originalDiscount:
                          category.originalDiscount ?? category.discount ?? 0,
                      currency: widget.currency,
                      isSelected: true,
                      showSelectedBorder: true,
                      isTapEnabled: false,
                      height: 70.h,
                    ),
                    SizedBox(height: 8.h),
                  ],
                ),
              ),
            ],
          ),
          if (availableCount == 0)
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8.h),
                child: Text(
                  'All slots for this day are not available.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 10.sp,
                    color: const Color(0xFF212529),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            )
          else if (unavailableCount > 0)
            Container(
              width: double.infinity,
              margin: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3CD),
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: const Color(0xFFFFECB5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: const Color(0xFF856404),
                    size: 16.sp,
                  ),
                  SizedBox(height: 8.w),
                  const Divider(height: 1, color: Color(0xFF856404)),
                  SizedBox(height: 8.w),
                  Text(
                    '$availableCount slots for this day are available & $unavailableCount slots are not available.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp,
                      color: const Color(0xFF856404),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          if (availableCount > 0) ...[
            SizedBox(height: 4.h),
            CoachSelectorButton(
              state: state,
              controller: controller,
              coachModels: uniqueCoaches,
              slotTitle: '$courtLabel | ${state.selectedSlotType ?? ''}',
              date: widget.date,
              fullSlotCourtId: widget.courtModel.id,
              fullSlotType: state.selectedSlotType ?? '',
            ),
          ],
        ],
      ),
    );
  }
}

String _buildFullSlotCoachKey({
  required DateTime date,
  required int courtId,
  required String selectedSlotType,
  required int? coachId,
}) {
  return 'full_slot_${_formatDateKey(date)}_${courtId}_${selectedSlotType}_${coachId ?? 0}';
}

String _getCoachDisplayName(CoachModel coach) {
  final name = coach.coachName?.trim();
  if (name != null && name.isNotEmpty) {
    return name;
  }

  return 'Coach ${coach.userId ?? coach.coachId ?? ''}'.trim();
}

String _getInitials(String value) {
  final parts = value
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();

  if (parts.isEmpty) {
    return 'C';
  }

  return parts.take(2).map((part) => part[0]).join().toUpperCase();
}

Widget _buildCoachAvatar({required String label, String? imageUrl}) {
  final trimmedUrl = imageUrl?.trim();
  final hasImage = trimmedUrl != null && trimmedUrl.isNotEmpty;

  return Container(
    width: 32.w,
    height: 32.w,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFFE9F2FF),
      border: Border.all(color: const Color(0xFFD4E4FF)),
      image: hasImage
          ? DecorationImage(
              image: NetworkImage(trimmedUrl),
              fit: BoxFit.cover,
              onError: (_, __) {},
            )
          : null,
    ),
    child: hasImage
        ? null
        : Center(
            child: Text(
              _getInitials(label),
              style: TextStyle(
                color: const Color(0xFF007BFF),
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
  );
}

class CoachSelectorButton extends StatefulWidget {
  final SelectedClubBookingState state;
  final SelectedClubBookingController controller;
  final List<String>? coachNames;
  final List<CoachModel>? coachModels;
  final String slotTitle;
  final String? selectionKey;
  final String? displayLabel;
  final DateTime date;

  // For full slot only
  final int? fullSlotCourtId;
  final String? fullSlotType;
  final bool enableDefaultSelection;

  const CoachSelectorButton({
    super.key,
    required this.state,
    required this.controller,
    this.coachNames,
    this.coachModels,
    required this.slotTitle,
    this.selectionKey,
    this.displayLabel,
    required this.date,
    this.fullSlotCourtId,
    this.fullSlotType,
    this.enableDefaultSelection = true,
  });

  @override
  State<CoachSelectorButton> createState() => _CoachSelectorButtonState();
}

class _CoachSelectorButtonState extends State<CoachSelectorButton> {
  String? _lastDefaultSelectionSignature;

  void _applyDefaultCoachSelection({
    required bool isFullSlot,
    required String resolvedSelectionKey,
  }) {
    if (!widget.enableDefaultSelection) {
      return;
    }

    if (isFullSlot) {
      return;
    }

    final coachNames = widget.coachNames ?? const <String>[];
    final firstCoachName = coachNames.isNotEmpty ? coachNames.first.trim() : '';
    final signature =
        '${_formatDateKey(widget.date)}|$resolvedSelectionKey|$firstCoachName';

    if (_lastDefaultSelectionSignature == signature) {
      return;
    }

    _lastDefaultSelectionSignature = signature;

    if (firstCoachName.isEmpty) {
      return;
    }

    final hasExistingSelectionForDropdown = coachNames.any((String name) {
      final key = _buildCoachSelectionKey(
        date: widget.date,
        slotTitle: resolvedSelectionKey,
        coachName: name,
      );
      return widget.state.selectedCoaches.containsKey(key);
    });

    if (hasExistingSelectionForDropdown) {
      return;
    }

    final key = _buildCoachSelectionKey(
      date: widget.date,
      slotTitle: resolvedSelectionKey,
      coachName: firstCoachName,
    );

    final updatedSelections = Map<String, bool>.from(
      widget.state.selectedCoaches,
    )..[key] = true;

    if (updatedSelections.length == widget.state.selectedCoaches.length) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.updateSelectedCoaches(updatedSelections);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isFullSlot = widget.coachModels != null;
    final resolvedSelectionKey = widget.selectionKey ?? widget.slotTitle;

    _applyDefaultCoachSelection(
      isFullSlot: isFullSlot,
      resolvedSelectionKey: resolvedSelectionKey,
    );

    final selectedCount = isFullSlot
        ? (widget.coachModels ?? []).where((CoachModel coach) {
            final coachId = _getCoachIdentity(coach);
            final key = _buildFullSlotCoachKey(
              date: widget.date,
              courtId: widget.fullSlotCourtId ?? 0,
              selectedSlotType: widget.fullSlotType ?? '',
              coachId: coachId,
            );
            return widget.state.selectedCoaches[key] == true;
          }).length
        : (widget.coachNames ?? []).where((String name) {
            final key = _buildCoachSelectionKey(
              date: widget.date,
              slotTitle: resolvedSelectionKey,
              coachName: name,
            );
            return widget.state.selectedCoaches[key] == true;
          }).length;

    debugPrint('══════════════════════════════');
    debugPrint('🎯 COACH SELECTOR BUTTON');
    debugPrint('📅 Date: ${_formatDateKey(widget.date)}');
    debugPrint('🏟️ Slot Title: ${widget.slotTitle}');
    debugPrint('🏟️ CourtId: ${widget.fullSlotCourtId}');
    debugPrint('📦 Slot Type: ${widget.fullSlotType}');
    debugPrint(
      '👥 Total Coaches: ${widget.coachModels?.length ?? widget.coachNames?.length ?? 0}',
    );
    debugPrint('✅ Selected Count: $selectedCount');

    if (widget.coachModels != null) {
      for (final coach in widget.coachModels!) {
        final key = _buildFullSlotCoachKey(
          date: widget.date,
          courtId: widget.fullSlotCourtId ?? 0,
          selectedSlotType: widget.fullSlotType ?? '',
          coachId: _getCoachIdentity(coach),
        );

        debugPrint(
          '🔑 CoachKey: $key | Selected: ${widget.state.selectedCoaches[key]}',
        );
      }
    }

    debugPrint('══════════════════════════════');

    return InkWell(
      onTap: () {
        showDialog(
          context: context,
          builder: (context) => _CoachSelectionDialog(
            state: widget.state,
            controller: widget.controller,
            coachNames: widget.coachNames,
            coachModels: widget.coachModels,
            slotTitle: widget.slotTitle,
            selectionKey: resolvedSelectionKey,
            displayLabel: widget.displayLabel,
            date: widget.date,
            fullSlotCourtId: widget.fullSlotCourtId,
            fullSlotType: widget.fullSlotType,
          ),
        );
      },
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8.r),
          color: Colors.white,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selectedCount > 0 ? '$selectedCount Selected' : 'Select Coach',
                style: GoogleFonts.poppins(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down,
              color: Colors.grey.shade600,
              size: 16.sp,
            ),
          ],
        ),
      ),
    );
  }
}

class _CoachSelectionDialog extends StatefulWidget {
  final SelectedClubBookingState state;
  final SelectedClubBookingController controller;
  final List<String>? coachNames;
  final List<CoachModel>? coachModels;
  final String slotTitle;
  final String? selectionKey;
  final String? displayLabel;
  final DateTime date;

  //NEW
  final int? fullSlotCourtId;
  final String? fullSlotType;

  const _CoachSelectionDialog({
    required this.state,
    required this.controller,
    this.coachNames,
    this.coachModels,
    required this.slotTitle,
    this.selectionKey,
    this.displayLabel,
    required this.date,

    //NEW
    this.fullSlotCourtId,
    this.fullSlotType,
  });

  @override
  State<_CoachSelectionDialog> createState() => _CoachSelectionDialogState();
}

class _CoachSelectionDialogState extends State<_CoachSelectionDialog> {
  late Map<String, bool> _tempSelectedCoaches;

  @override
  void initState() {
    super.initState();
    _tempSelectedCoaches = Map<String, bool>.from(widget.state.selectedCoaches);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Padding(
            padding: EdgeInsets.all(16.r),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(right: 28.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Coaches for',
                        style: GoogleFonts.poppins(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      SizedBox(height: 6.h),

                      Container(
                        width: double.infinity,
                        height: 1,
                        color: Colors.grey.shade300,
                      ),

                      SizedBox(height: 6.h),

                      Text(
                        widget.displayLabel ?? _formatTime(widget.slotTitle),
                        style: GoogleFonts.poppins(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.black45,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 16.h),

                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        if ((widget.coachModels ?? []).isNotEmpty)
                          ...(widget.coachModels ?? []).map((coach) {
                            return Padding(
                              padding: EdgeInsets.only(bottom: 8.h),
                              child: _buildCoachModelRow(coach),
                            );
                          }),

                        if ((widget.coachNames ?? []).isNotEmpty)
                          ...(widget.coachNames ?? []).map((name) {
                            return Padding(
                              padding: EdgeInsets.only(bottom: 8.h),
                              child: _buildCoachRow(name),
                            );
                          }),

                        if ((widget.coachModels ?? []).isEmpty &&
                            (widget.coachNames ?? []).isEmpty)
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 16.h),
                            child: Center(
                              child: Text(
                                'No coaches available for this slot',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.sp,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: 12.h),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      widget.controller.updateSelectedCoaches(
                        _tempSelectedCoaches,
                      );
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF007BFF),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                    ),
                    child: Text(
                      'Done',
                      style: GoogleFonts.poppins(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            top: 8.h,
            right: 8.w,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => Navigator.pop(context),
                borderRadius: BorderRadius.circular(50.r),
                child: Container(
                  width: 30.w,
                  height: 30.w,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.close_rounded,
                      size: 18.sp,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoachRow(String name) {
    final resolvedSelectionKey = widget.selectionKey ?? widget.slotTitle;
    final coachKey = _buildCoachSelectionKey(
      date: widget.date,
      slotTitle: resolvedSelectionKey,
      coachName: name,
    );

    final isSelected = _tempSelectedCoaches[coachKey] ?? false;

    return InkWell(
      onTap: () {
        final newValue = !isSelected;
        setState(() {
          if (newValue) {
            final prefix =
                '${_formatDateKey(widget.date)}|$resolvedSelectionKey|';
            _tempSelectedCoaches.removeWhere(
              (key, _) => key.startsWith(prefix),
            );
            _tempSelectedCoaches[coachKey] = true;
          } else {
            _tempSelectedCoaches[coachKey] = false;
          }
        });
      },
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 12.w),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? const Color(0xFF007BFF) : Colors.grey.shade300,
          ),
          borderRadius: BorderRadius.circular(8.r),
          color: isSelected
              ? const Color(0xFF007BFF).withOpacity(0.05)
              : Colors.transparent,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.max,
          children: [
            SizedBox(
              width: 18.w,
              height: 18.w,
              child: Checkbox(
                value: isSelected,
                onChanged: (v) {
                  final newValue = v ?? false;
                  setState(() {
                    if (newValue) {
                      final prefix =
                          '${_formatDateKey(widget.date)}|$resolvedSelectionKey|';
                      _tempSelectedCoaches.removeWhere(
                        (key, _) => key.startsWith(prefix),
                      );
                      _tempSelectedCoaches[coachKey] = true;
                    } else {
                      _tempSelectedCoaches[coachKey] = false;
                    }
                  });
                },
                activeColor: const Color(0xFF007BFF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4.r),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            _buildCoachAvatar(label: name),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w500,
                  color: isSelected ? const Color(0xFF007BFF) : Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoachModelRow(CoachModel coach) {
    final courtId = widget.fullSlotCourtId ?? 0;
    final selectedSlotType = widget.fullSlotType ?? '';

    final coachKey = _buildFullSlotCoachKey(
      date: widget.date,
      courtId: courtId,
      selectedSlotType: selectedSlotType,
      coachId: _getCoachIdentity(coach),
    );

    final isSelected = _tempSelectedCoaches[coachKey] ?? false;

    final coachName = _getCoachDisplayName(coach);

    final rateText = coach.currency != null && coach.hourlySessionRate != null
        ? '${coach.currency} ${coach.hourlySessionRate}/hr'
        : '';

    return InkWell(
      onTap: () {
        final newValue = !isSelected;

        setState(() {
          if (newValue) {
            final prefix =
                'full_slot_${_formatDateKey(widget.date)}_${courtId}_${selectedSlotType}_';
            _tempSelectedCoaches.removeWhere(
              (key, _) => key.startsWith(prefix),
            );
            _tempSelectedCoaches[coachKey] = true;
          } else {
            _tempSelectedCoaches[coachKey] = false;
          }
        });

        debugPrint('══════════════════════════════');
        debugPrint('🟡 TEMP COACH SELECTION CHANGED');
        debugPrint('📅 Date: ${_formatDateKey(widget.date)}');
        debugPrint('🏟️ CourtId: $courtId');
        debugPrint('📦 SlotType: $selectedSlotType');
        debugPrint('⏰ Slot: ${widget.slotTitle}');
        debugPrint('👨‍🏫 CoachId: ${_getCoachIdentity(coach)}');
        debugPrint('🔑 CoachKey: $coachKey');
        debugPrint('➡️ Temp Selected: $newValue');
        debugPrint('══════════════════════════════');
      },
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 12.w),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? const Color(0xFF007BFF) : Colors.grey.shade300,
          ),
          borderRadius: BorderRadius.circular(8.r),
          color: isSelected
              ? const Color(0xFF007BFF).withOpacity(0.05)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 18.w,
              height: 18.w,
              child: Checkbox(
                value: isSelected,
                onChanged: (v) {
                  final newValue = v ?? false;

                  setState(() {
                    if (newValue) {
                      final prefix =
                          'full_slot_${_formatDateKey(widget.date)}_${courtId}_${selectedSlotType}_';
                      _tempSelectedCoaches.removeWhere(
                        (key, _) => key.startsWith(prefix),
                      );
                      _tempSelectedCoaches[coachKey] = true;
                    } else {
                      _tempSelectedCoaches[coachKey] = false;
                    }
                  });

                  debugPrint('══════════════════════════════');
                  debugPrint('☑️ TEMP CHECKBOX CHANGED');
                  debugPrint('📅 Date: ${_formatDateKey(widget.date)}');
                  debugPrint('🏟️ CourtId: $courtId');
                  debugPrint('📦 SlotType: $selectedSlotType');
                  debugPrint('👨‍🏫 CoachId: ${_getCoachIdentity(coach)}');
                  debugPrint('🔑 CoachKey: $coachKey');
                  debugPrint('➡️ Temp Selected: $newValue');
                  debugPrint('══════════════════════════════');
                },
                activeColor: const Color(0xFF007BFF),
              ),
            ),

            SizedBox(width: 12.w),

            _buildCoachAvatar(label: coachName),

            SizedBox(width: 12.w),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    coachName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? const Color(0xFF007BFF)
                          : Colors.black87,
                    ),
                  ),

                  if (rateText.isNotEmpty)
                    Text(
                      rateText,
                      style: GoogleFonts.poppins(
                        fontSize: 10.sp,
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MultipleSlotSummaryView extends StatefulWidget {
  final dynamic slotsResponse;
  final Map<int, String> courtNames;
  final VoidCallback onNext;
  final VoidCallback onCancel;
  final Set<String> selectedSummarySlots;
  final Function(String) onToggle;
  final bool canShowPrivilegeSlots;
  final Map<String, bool>? selectedCoaches;
  final Function(String coachKey, bool isSelected)? onCoachToggle;
  final DateTime? selectedDate;
  final String? defaultCurrency;
  final bool isReviewMode;

  const MultipleSlotSummaryView({
    super.key,
    required this.slotsResponse,
    required this.courtNames,
    required this.onNext,
    required this.onCancel,
    required this.selectedSummarySlots,
    required this.onToggle,
    this.canShowPrivilegeSlots = false,
    this.selectedCoaches,
    this.onCoachToggle,
    this.selectedDate,
    this.defaultCurrency,
    this.isReviewMode = false,
  });

  @override
  State<MultipleSlotSummaryView> createState() => _MultipleSlotSummaryViewState();
}

class _MultipleSlotSummaryViewState extends State<MultipleSlotSummaryView> {
  // Map of courtSlotKey ('${category}_${courtId}') to selected coachId
  final Map<String, int> _selectedCoachPerCourt = {};

  String _slotKey(String category, String status, int courtId, num perSlotAmt) {
    return '${category}_${status}_${courtId}_$perSlotAmt';
  }

  String _formatLegacyCoachKey(String category, String courtName, String coachName) {
    final dateStr = DateFormat('yyyy-MM-dd').format(widget.selectedDate ?? DateTime.now());
    final slotTitle = '$courtName | $category';
    return '$dateStr|$slotTitle|$coachName';
  }

  void _onCoachTap({
    required String category,
    required int courtId,
    required num perSlotAmt,
    required RepeatedCoachDataModel coach,
    required String courtName,
    required List<RepeatedCoachDataModel> allCourtCoaches,
  }) {
    final courtKey = '${category}_$courtId';
    final slotKey = _slotKey(category, 'available', courtId, perSlotAmt);
    final coachId = coach.coachId ?? coach.user?.userId ?? 0;
    final isCurrentlySelected = _isCoachSelected(category, courtId, coach, courtName);

    setState(() {
      if (isCurrentlySelected) {
        _selectedCoachPerCourt[courtKey] = -1;
      } else {
        _selectedCoachPerCourt[courtKey] = coachId;
      }
    });

    if (!isCurrentlySelected) {
      // Unselect any other coach previously chosen on this court
      for (final otherCoach in allCourtCoaches) {
        final otherCoachId = otherCoach.coachId ?? otherCoach.user?.userId ?? 0;
        if (otherCoachId != coachId) {
          final otherLegacyKey = _formatLegacyCoachKey(
            category,
            courtName,
            otherCoach.coachFullName,
          );
          if (widget.selectedCoaches?[otherLegacyKey] == true) {
            widget.onCoachToggle?.call(otherLegacyKey, false);
          }
        }
      }
    }

    // Automatically ensure the parent court slot is selected
    if (!isCurrentlySelected && !widget.selectedSummarySlots.contains(slotKey)) {
      widget.onToggle(slotKey);
    }

    final legacyKey = _formatLegacyCoachKey(category, courtName, coach.coachFullName);
    widget.onCoachToggle?.call(legacyKey, !isCurrentlySelected);
  }

  void _onCourtTap({
    required String category,
    required String status,
    required int courtId,
    required num perSlotAmt,
    required String courtName,
    List<RepeatedCoachDataModel>? coaches,
  }) {
    final slotKey = _slotKey(category, status, courtId, perSlotAmt);
    final isSelected = widget.selectedSummarySlots.contains(slotKey);

    widget.onToggle(slotKey);

    // If court is deselected, also uncheck any coach assigned to it
    if (isSelected) {
      final courtKey = '${category}_$courtId';
      setState(() {
        _selectedCoachPerCourt[courtKey] = -1;
      });
      if (coaches != null) {
        for (final coach in coaches) {
          final legacyKey = _formatLegacyCoachKey(category, courtName, coach.coachFullName);
          if (widget.selectedCoaches?[legacyKey] == true) {
            widget.onCoachToggle?.call(legacyKey, false);
          }
        }
      }
    }
  }

  bool _isCoachSelected(String category, int courtId, RepeatedCoachDataModel coach, String courtName) {
    final courtKey = '${category}_$courtId';
    final coachId = coach.coachId ?? coach.user?.userId ?? 0;
    if (_selectedCoachPerCourt.containsKey(courtKey)) {
      return _selectedCoachPerCourt[courtKey] == coachId;
    }

    if (widget.selectedCoaches != null) {
      final legacyKey = _formatLegacyCoachKey(category, courtName, coach.coachFullName);
      if (widget.selectedCoaches![legacyKey] == true) {
        return true;
      }
    }
    return false;
  }

  String _resolveCurrency(dynamic slot, RepeatedCoachDataModel? coach) {
    if (coach?.currency != null && coach!.currency!.isNotEmpty) {
      return coach.currency!;
    }
    if (slot != null) {
      try {
        final slotCurr = slot.currency;
        if (slotCurr != null && slotCurr.toString().isNotEmpty) {
          return slotCurr.toString();
        }
      } catch (_) {}
    }
    if (widget.defaultCurrency != null && widget.defaultCurrency!.isNotEmpty) {
      return widget.defaultCurrency!;
    }
    return 'USD';
  }

  @override
  Widget build(BuildContext context) {
    final response = widget.slotsResponse;
    if (response == null) {
      return const SizedBox.shrink();
    }

    final dynamic general = response.general;
    final dynamic privilege = response.privilege;

    final List<dynamic> generalAvailable = general?.available ?? [];
    final List<dynamic> generalWaiting = general?.waiting ?? [];
    final List<dynamic> privilegeAvailable = privilege?.available ?? [];
    final List<dynamic> privilegeWaiting = privilege?.waiting ?? [];

    final bool hasGeneral =
        generalAvailable.any((g) => (g.slots ?? []).any((s) {
          if (!widget.isReviewMode) return true;
          final courtId = s.courtId ?? 0;
          final perSlotAmt = s.perSlotAmt ?? 0;
          return widget.selectedSummarySlots.contains(_slotKey('general', 'available', courtId, perSlotAmt));
        })) ||
        generalWaiting.any((g) => (g.slots ?? []).any((s) {
          if (!widget.isReviewMode) return true;
          final courtId = s.courtId ?? 0;
          final perSlotAmt = s.perSlotAmt ?? 0;
          return widget.selectedSummarySlots.contains(_slotKey('general', 'waiting', courtId, perSlotAmt));
        }));

    final bool hasPrivilege =
        (widget.isReviewMode || widget.canShowPrivilegeSlots) &&
        (privilegeAvailable.any((p) => (p.slots ?? []).any((s) {
          if (!widget.isReviewMode) return true;
          final courtId = s.courtId ?? 0;
          final perSlotAmt = s.perSlotAmt ?? 0;
          return widget.selectedSummarySlots.contains(_slotKey('privilege', 'available', courtId, perSlotAmt));
        })) ||
        privilegeWaiting.any((p) => (p.slots ?? []).any((s) {
          if (!widget.isReviewMode) return true;
          final courtId = s.courtId ?? 0;
          final perSlotAmt = s.perSlotAmt ?? 0;
          return widget.selectedSummarySlots.contains(_slotKey('privilege', 'waiting', courtId, perSlotAmt));
        })));

    if (!hasGeneral && !hasPrivilege) {
      return Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(20.r),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.w),
          ),
          child: Column(
            children: [
              Icon(
                Icons.event_busy_outlined,
                size: 38.sp,
                color: Colors.grey.shade400,
              ),
              SizedBox(height: 8.h),
              Text(
                'No slots available for the selected criteria.',
                style: GoogleFonts.poppins(
                  fontSize: 13.sp,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasPrivilege) ...[
          _buildCard(
            title: 'Privilege Slots',
            availableGroups: privilegeAvailable,
            waitingGroups: privilegeWaiting,
            category: 'privilege',
          ),
          if (hasGeneral) SizedBox(height: 14.h),
        ],
        if (hasGeneral) ...[
          _buildCard(
            title: 'General Slots',
            availableGroups: generalAvailable,
            waitingGroups: generalWaiting,
            category: 'general',
          ),
        ],
      ],
    );
  }

  String _formatCourtName(String rawName) {
    var name = rawName.trim();
    name = name.replaceAll(RegExp(r'^(Court\s*)+', caseSensitive: false), 'Court ');
    name = name.replaceAllMapped(
      RegExp(r'^(Court)\s*(\d+)$', caseSensitive: false),
      (m) => '${m[1]} ${m[2]}',
    );
    if (RegExp(r'^\d+$').hasMatch(name)) {
      name = 'Court $name';
    }
    return name;
  }

  Widget _buildCard({
    required String title,
    required List<dynamic> availableGroups,
    required List<dynamic> waitingGroups,
    required String category,
  }) {
    final availableSlots = availableGroups
        .expand((g) => g.slots ?? [])
        .where((slot) {
          if (!widget.isReviewMode) return true;
          final courtId = slot.courtId ?? 0;
          final perSlotAmt = slot.perSlotAmt ?? 0;
          final slotKey = _slotKey(category, 'available', courtId, perSlotAmt);
          return widget.selectedSummarySlots.contains(slotKey);
        })
        .toList();

    final waitingSlots = waitingGroups
        .expand((g) => g.slots ?? [])
        .where((slot) {
          if (!widget.isReviewMode) return true;
          final courtId = slot.courtId ?? 0;
          final perSlotAmt = slot.perSlotAmt ?? 0;
          final slotKey = _slotKey(category, 'waiting', courtId, perSlotAmt);
          return widget.selectedSummarySlots.contains(slotKey);
        })
        .toList();

    if (availableSlots.isEmpty && waitingSlots.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: widget.isReviewMode ? 6.w : 12.w,
        vertical: 6.h,
      ),
      padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 16.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFE8EEF5), // Soft pale ice-blue at top
            Color(0xFFC8DCEF), // Soft sky-blue at bottom
          ],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 1.2.w,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1B365D).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Title (e.g., Privilege Slots, General Slots)
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 14.5.sp,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1E293B),
            ),
          ),
          SizedBox(height: 14.h),

          // Available Slots Section
          if (availableSlots.isNotEmpty) ...[
            Text(
              'AVAILABLE SLOTS',
              style: GoogleFonts.poppins(
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF475569),
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 10.h),
            ...availableSlots.map((slot) => _buildAvailableCourtWithCoaches(slot, category)),
          ],

          // Waiting Slots Section
          if (waitingSlots.isNotEmpty) ...[
            SizedBox(height: availableSlots.isNotEmpty ? 18.h : 0),
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: 'WAITING SLOTS ',
                    style: GoogleFonts.poppins(
                      fontSize: 10.5.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF475569),
                      letterSpacing: 0.5,
                    ),
                  ),
                  TextSpan(
                    text: '(Not Charged Until Confirmed)',
                    style: GoogleFonts.poppins(
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.w400,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 10.h),
            ...waitingSlots.map((slot) => _buildWaitingCourtRow(slot, category)),
          ],
        ],
      ),
    );
  }

  Widget _buildAvailableCourtWithCoaches(dynamic slot, String category) {
    final courtId = slot.courtId ?? 0;
    final rawCourtName = widget.courtNames[courtId] ?? 'Court $courtId';
    final courtName = _formatCourtName(rawCourtName);
    final perSlotAmt = slot.perSlotAmt ?? 0;
    final slotKey = _slotKey(category, 'available', courtId, perSlotAmt);
    final isCourtSelected = widget.isReviewMode || widget.selectedSummarySlots.contains(slotKey);

    final rawCoaches = slot.coaches ?? [];
    final List<RepeatedCoachDataModel> coaches = [];
    for (final c in rawCoaches) {
      if (c is RepeatedCoachDataModel) {
        coaches.add(c);
      } else if (c is Map<String, dynamic>) {
        coaches.add(RepeatedCoachDataModel.fromJson(c));
      }
    }

    final currency = _resolveCurrency(slot, coaches.isNotEmpty ? coaches.first : null);

    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Court Line
          InkWell(
            onTap: widget.isReviewMode
                ? null
                : () => _onCourtTap(
                    category: category,
                    status: 'available',
                    courtId: courtId,
                    perSlotAmt: perSlotAmt,
                    courtName: courtName,
                    coaches: coaches,
                  ),
            child: Container(
              padding: EdgeInsets.symmetric(
                vertical: 3.h,
                horizontal: 4.w,
              ),
              decoration: isCourtSelected
                  ? BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(6.r),
                    )
                  : null,
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            courtName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF007BFF),
                              decoration: TextDecoration.underline,
                              decorationColor: const Color(0xFF007BFF),
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Text(
                          '$perSlotAmt $currency/Slot',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF334155),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 6.w),
                  // Pill Box with Slot Count
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.5.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6.r),
                      border: Border.all(color: const Color(0xFFCBD5E1), width: 1.w),
                    ),
                    child: Text(
                      '${slot.noSlots ?? 0}',
                      style: GoogleFonts.poppins(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    'Slots',
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    '$currency ${slot.totalAmt ?? 0}',
                    style: GoogleFonts.poppins(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Coaches List under Court
          if (coaches.isNotEmpty)
            ...coaches.map((coach) {
              final isCoachChecked = _isCoachSelected(category, courtId, coach, courtName);
              final coachRateNum = double.tryParse(coach.hourlySessionRate ?? '') ??
                  (coach.thirtyMinsSessionRate?.toDouble() ?? 0.0);
              final coachTotal = ((slot.noSlots ?? 1) * coachRateNum).toInt();
              final coachCurrency = coach.currency ?? currency;

              return Padding(
                padding: EdgeInsets.only(top: 6.h),
                child: InkWell(
                  onTap: () => _onCoachTap(
                    category: category,
                    courtId: courtId,
                    perSlotAmt: perSlotAmt,
                    coach: coach,
                    courtName: courtName,
                    allCourtCoaches: coaches,
                  ),
                  borderRadius: BorderRadius.circular(6.r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 2.h, horizontal: 4.w),
                    child: Row(
                      children: [
                        // Reduced Checkbox
                        SizedBox(
                          width: 14.w,
                          height: 14.w,
                          child: Transform.scale(
                            scale: 0.78,
                            child: Checkbox(
                              value: isCoachChecked,
                              onChanged: (_) => _onCoachTap(
                                category: category,
                                courtId: courtId,
                                perSlotAmt: perSlotAmt,
                                coach: coach,
                                courtName: courtName,
                                allCourtCoaches: coaches,
                              ),
                              activeColor: const Color(0xFF1E3A5F),
                              side: const BorderSide(color: Color(0xFF475569), width: 1.2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(3.r),
                              ),
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                            ),
                          ),
                        ),
                        SizedBox(width: 6.w),

                        // Coach Circular Avatar
                        CircleAvatar(
                          radius: 12.r,
                          backgroundColor: const Color(0xFF007BFF).withValues(alpha: 0.15),
                          backgroundImage: (coach.user?.companyLogoUrl != null &&
                                  coach.user!.companyLogoUrl!.isNotEmpty)
                              ? NetworkImage(coach.user!.companyLogoUrl!)
                              : null,
                          child: (coach.user?.companyLogoUrl == null ||
                                  coach.user!.companyLogoUrl!.isEmpty)
                              ? Text(
                                  coach.coachFullName.isNotEmpty
                                      ? coach.coachFullName[0].toUpperCase()
                                      : 'C',
                                  style: GoogleFonts.poppins(
                                    fontSize: 10.sp,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF007BFF),
                                  ),
                                )
                              : null,
                        ),
                        SizedBox(width: 6.w),

                        // Coach Name & Rate (Expanded so it prevents row overflow)
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                coach.coachFullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF007BFF),
                                ),
                              ),
                              Text(
                                '${coach.hourlySessionRate ?? ""} $coachCurrency/Slot',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 9.5.sp,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF007BFF),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // If coach is checked, display slot pill and total
                        if (isCoachChecked) ...[
                          SizedBox(width: 6.w),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6.r),
                              border: Border.all(color: const Color(0xFFCBD5E1), width: 1.w),
                            ),
                            child: Text(
                              '${slot.noSlots ?? 0}',
                              style: GoogleFonts.poppins(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            'Slots',
                            style: GoogleFonts.poppins(
                              fontSize: 10.sp,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            '$coachCurrency ${coachTotal > 0 ? coachTotal : (slot.totalAmt ?? 0)}',
                            style: GoogleFonts.poppins(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildWaitingCourtRow(dynamic slot, String category) {
    final courtId = slot.courtId ?? 0;
    final rawCourtName = widget.courtNames[courtId] ?? 'Court $courtId';
    final courtName = _formatCourtName(rawCourtName);
    final perSlotAmt = slot.perSlotAmt ?? 0;
    final slotKey = _slotKey(category, 'waiting', courtId, perSlotAmt);
    final isSelected = widget.isReviewMode || widget.selectedSummarySlots.contains(slotKey);
    final currency = _resolveCurrency(slot, null);

    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: InkWell(
        onTap: widget.isReviewMode
            ? null
            : () => _onCourtTap(
                category: category,
                status: 'waiting',
                courtId: courtId,
                perSlotAmt: perSlotAmt,
                courtName: courtName,
              ),
        borderRadius: BorderRadius.circular(6.r),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 4.w),
          decoration: isSelected
              ? BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(6.r),
                )
              : null,
          child: Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        courtName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF007BFF),
                          decoration: TextDecoration.underline,
                          decorationColor: const Color(0xFF007BFF),
                        ),
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      '$perSlotAmt $currency/Slot',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 6.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.5.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6.r),
                  border: Border.all(color: const Color(0xFFCBD5E1), width: 1.w),
                ),
                child: Text(
                  '${slot.noSlots ?? 0}',
                  style: GoogleFonts.poppins(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E293B),
                  ),
                ),
              ),
              SizedBox(width: 4.w),
              Text(
                'Slots',
                style: GoogleFonts.poppins(
                  fontSize: 10.sp,
                  color: const Color(0xFF64748B),
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                '$currency ${slot.totalAmt ?? 0}',
                style: GoogleFonts.poppins(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BookingBottomButtons extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onCancel;

  const BookingBottomButtons({
    super.key,
    required this.onNext,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: onCancel,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.black87),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.r),
              ),
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
            ),
            child: Text(
              'Cancel',
              style: GoogleFonts.poppins(
                color: Colors.black87,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          ElevatedButton(
            onPressed: onNext,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF343A5E),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.r),
              ),
              padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 8.h),
            ),
            child: Text(
              'Next',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class GuestSeatingCard extends StatefulWidget {
  final int maxCapacity;
  final ValueChanged<bool>? onAllowGuestsChanged;
  final ValueChanged<int>? onGuestsCountChanged;
  final bool initialAllowGuests;
  final int initialGuestsCount;

  const GuestSeatingCard({
    super.key,
    this.maxCapacity = 100,
    this.onAllowGuestsChanged,
    this.onGuestsCountChanged,
    this.initialAllowGuests = true,
    this.initialGuestsCount = 100,
  });

  @override
  State<GuestSeatingCard> createState() => _GuestSeatingCardState();
}

class _GuestSeatingCardState extends State<GuestSeatingCard> {
  late bool _allowGuests;
  late int _selectedGuests;

  @override
  void initState() {
    super.initState();
    _allowGuests = widget.initialAllowGuests;
    _selectedGuests = widget.initialGuestsCount.clamp(0, widget.maxCapacity);
  }

  void _showGuestPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.55,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            children: [
              SizedBox(height: 12.h),
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'Number of Guests',
                style: GoogleFonts.poppins(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF343A40),
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                'Select the total number of guests to invite',
                style: GoogleFonts.poppins(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w400,
                  color: Colors.grey.shade600,
                ),
              ),
              SizedBox(height: 20.h),
              Expanded(
                child: GridView.builder(
                  padding: EdgeInsets.fromLTRB(44.w, 0, 44.w, 16.h),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 8.h,
                    crossAxisSpacing: 8.w,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: widget.maxCapacity,
                  itemBuilder: (context, index) {
                    final val = index + 1;
                    final isSelected = val == _selectedGuests;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedGuests = val;
                        });
                        widget.onGuestsCountChanged?.call(val);
                        Navigator.pop(context);
                      },
                      borderRadius: BorderRadius.circular(8.r),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF007BFF)
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF007BFF)
                                : Colors.grey.shade300,
                            width: 1.0,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF007BFF,
                                    ).withOpacity(0.25),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$val',
                          style: GoogleFonts.poppins(
                            fontSize: 11.sp,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF495057),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: 6.w, vertical: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 16.h),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE4EFF6), Color(0xFFA5C5E0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.white, width: 1.w),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Guest Seating Available',
                  style: GoogleFonts.poppins(
                    fontSize: 12.sp, // Reduced font size to keep in single line
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF343A40),
                  ),
                  maxLines: 1, // Ensure single line
                  overflow: TextOverflow
                      .ellipsis, // Optional: add ellipsis if it still overflows
                ),
              ),
              SizedBox(width: 4.w), // Add slight spacing between the two texts
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Max Guest Capacity ',
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp, // Reduced font size
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF495057),
                    ),
                  ),
                  Text(
                    '${widget.maxCapacity}',
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp, // Reduced font size
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF495057),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 20.h),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                SizedBox(
                  height: 24.h,
                  width: 44.w,
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: Switch(
                      value: _allowGuests,
                      activeColor: Colors.white,
                      activeTrackColor: const Color(0xFF2C3549),
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: Colors.grey.shade400,
                      trackOutlineColor: WidgetStateProperty.all(
                        Colors.transparent,
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (val) {
                        setState(() {
                          _allowGuests = val;
                        });
                        widget.onAllowGuestsChanged?.call(val);
                      },
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  'Allow Guests',
                  style: GoogleFonts.poppins(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF495057),
                  ),
                ),
                if (_allowGuests) ...[
                  SizedBox(width: 16.w),
                  Text(
                    'No Of Guests Inviting',
                    style: GoogleFonts.poppins(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF495057),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  GestureDetector(
                    onTap: () => _showGuestPicker(context),
                    child: Container(
                      height: 30.h,
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6.r),
                        border: Border.all(
                          color: Colors.grey.shade600,
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$_selectedGuests',
                            style: GoogleFonts.poppins(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          SizedBox(width: 6.w),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.black87,
                            size: 18.sp,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Container(
                    height: 32.h,
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C3549),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Invite Guests',
                      style: GoogleFonts.poppins(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

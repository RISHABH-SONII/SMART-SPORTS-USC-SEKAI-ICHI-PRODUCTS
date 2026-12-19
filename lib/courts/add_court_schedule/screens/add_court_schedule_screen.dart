import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/core/constants/app_strings.dart';
import 'package:smart_sports/courts/models/court_end_date_response.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/courts/add_court_schedule/controller/add_court_schedule_controller.dart';
import 'package:smart_sports/courts/add_court_schedule/widgets/branch_tabs_selector.dart';
import 'package:smart_sports/courts/add_court_schedule/widgets/court_card.dart';
import 'package:smart_sports/courts/add_court_schedule/widgets/court_schedule_colors.dart';
import 'package:smart_sports/courts/add_court_schedule/widgets/court_schedule_header.dart';
import 'package:smart_sports/shared/widgets/tab_selector.dart';
import 'package:smart_sports/courts/add_court_schedule/widgets/court_schedule_shimmer.dart';
import 'package:smart_sports/courts/controller/add_court_schedule_action_controller.dart';
import 'package:smart_sports/shared/widgets/search_menu_bar.dart';
import 'package:smart_sports/shared/widgets/form/time_picker_helper.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';

import '../../providers/branch_sports_provider.dart';
import '../../providers/court_delete_provider.dart';
import '../../providers/court_end_date_provider.dart';
import '../../providers/court_schedule_delete_provider.dart';
import '../models/court_schedule_ui_model.dart';
import '../widgets/add_billing_section.dart';
import '../widgets/coaches_section.dart';
import '../widgets/court_time_picker_sheet.dart';

// import '../../../role_specific/club/screens/courts/add_court_schedule/models/court_schedule_ui_model.dart';
// import '../../../role_specific/club/screens/courts/add_court_schedule/widgets/court_schedule/add_billing_section.dart';
// import '../../../role_specific/club/screens/courts/add_court_schedule/widgets/court_schedule/branch_sport_selector_card.dart';
// import '../../../role_specific/club/screens/courts/add_court_schedule/widgets/court_schedule/coaches_section.dart';
// import '../../../role_specific/club/screens/courts/add_court_schedule/widgets/court_schedule/common/court_schedule_colors.dart';
// import '../../../role_specific/club/screens/courts/add_court_schedule/widgets/court_schedule/court_card.dart';
// import '../../../role_specific/club/screens/courts/add_court_schedule/widgets/court_schedule/court_schedule_header.dart';
// import '../../../role_specific/club/screens/courts/add_court_schedule/widgets/court_schedule/offers_section.dart';
// import '../../../role_specific/club/screens/courts/add_court_schedule/widgets/court_schedule/schedule_top_action_bar.dart';

class AddCourtScheduleScreen extends ConsumerStatefulWidget {
  const AddCourtScheduleScreen({super.key});

  @override
  ConsumerState<AddCourtScheduleScreen> createState() =>
      _AddCourtScheduleScreenState();
}

class _AddCourtScheduleScreenState
    extends ConsumerState<AddCourtScheduleScreen> {
  String selectedBranch = '';
  String selectedSport = '';
  bool hasLoadedDefaultCourts = false;
  final TextEditingController _searchCtrl = TextEditingController();
  int _selectedCourtIndex = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCourtData({
    required String branch,
    required String sport,
    required AddCourtScheduleActionController actionController,
  }) async {
    final branchId = actionController.getSelectedBranchId(branch);
    final sportId = actionController.getSelectedSportId(
      selectedBranch: branch,
      selectedSport: sport,
    );

    debugPrint(
      'LOAD API branch=$branch branchId=$branchId sport=$sport sportId=$sportId',
    );

    if (branchId == 0 || sportId == 0) return;

    await ref
        .read(addCourtScheduleControllerProvider.notifier)
        .loadSchedule(branchId: branchId, sportId: sportId);

    if (!mounted) return;
    final coaches = actionController.getCoachesByBranchAndSport(
      selectedBranch: branch,
      selectedSport: sport,
    );
    // Always sync with master list, even if empty, so we don't show empty ghost cards
    ref.read(addCourtScheduleControllerProvider.notifier).setCoaches(coaches);
  }

  // ─── Delete Single Slot ───────────────────────────────────────────────────

  Future<void> _handleDeleteSlot({
    required CourtModel court,
    required ScheduleModel schedule,
    required int dayIndex,
  }) async {
    final notifier = ref.read(addCourtScheduleControllerProvider.notifier);

    void removeAndRefresh() {
      schedule.days.removeAt(dayIndex);
      notifier.setCourts([
        ...ref.read(addCourtScheduleControllerProvider).courts,
      ]);
    }

    // Guard: last slot cannot be removed.
    if (schedule.days.length <= 1) {
      _showToast(
        summary: 'Cannot Remove',
        message: 'At least one slot is required per schedule.',
        color: Colors.orange,
      );
      return;
    }

    final slot = schedule.days[dayIndex];

    // New slot (no API id) or new court — remove locally, no check needed.
    if (slot.slotId == null || court.courtId == null) {
      removeAndRefresh();
      _showToast(
        summary: 'Slot Removed',
        message:
            'Slot has been removed successfully. Click Save to apply changes.',
        color: Colors.green,
      );
      return;
    }

    // Existing slot — check bookings via validate API.
    try {
      final validation = await ref
          .read(courtScheduleDeleteProvider.notifier)
          .validateScheduleDelete(
            courtId: court.courtId!,
            slotStartDate: schedule.startDate,
          );

      if (!mounted) return;

      final lastBookingDate = validation.lastBookingDate ?? '';
      if (lastBookingDate.isNotEmpty) {
        final lastDate = DateTime.tryParse(lastBookingDate);
        final todayOnly = DateTime(
          DateTime.now().year,
          DateTime.now().month,
          DateTime.now().day,
        );
        if (lastDate != null && !lastDate.isBefore(todayOnly)) {
          _showToast(
            summary: 'Cannot Remove',
            message: 'Booking exists for this schedule until $lastBookingDate.',
            color: Colors.orange,
          );
          return;
        }
      }

      removeAndRefresh();
      _showToast(
        summary: 'Slot Removed',
        message:
            'Slot has been removed successfully. Click Save to apply changes.',
        color: Colors.green,
      );
    } catch (_) {
      if (!mounted) return;
      _showToast(
        summary: 'Error',
        message: 'Unable to check slot booking.',
        color: Colors.red,
      );
    }
  }

  // ─── Add Schedule ─────────────────────────────────────────────────────────

  Future<void> _handleAddSchedule(CourtModel court) async {
    final notifier = ref.read(addCourtScheduleControllerProvider.notifier);

    void addAndRefresh([String startDate = '']) {
      final s = ScheduleModel.empty();
      if (startDate.isNotEmpty) s.startDate = startDate;
      court.schedules.add(s);
      notifier.setCourts([
        ...ref.read(addCourtScheduleControllerProvider).courts,
      ]);
    }

    // New court — no existing bookings possible, add directly.
    if (court.courtId == null) {
      addAndRefresh();
      return;
    }

    try {
      final endDateResponse = await ref
          .read(courtEndDateProvider.notifier)
          .getLastBookingDate(courtId: court.courtId!);

      if (!mounted) return;

      final lastBookingDate = endDateResponse.lastBookingDate ?? '';

      // Case 1: No booking at all → add directly.
      if (lastBookingDate.isEmpty) {
        addAndRefresh();
        return;
      }

      final lastDate = DateTime.tryParse(lastBookingDate);
      final today = DateTime.now();
      final todayOnly = DateTime(today.year, today.month, today.day);

      // Case 3: Last booking is in the PAST → add directly.
      if (lastDate != null && lastDate.isBefore(todayOnly)) {
        addAndRefresh();
        return;
      }

      // Case 2: Last booking is in the FUTURE → show modal.
      if (!mounted) return;
      final chosenStartDate = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _LastBookingModal(lastBookingDate: lastBookingDate),
      );

      if (chosenStartDate == null) return; // user cancelled
      addAndRefresh(chosenStartDate);
    } catch (_) {
      if (!mounted) return;
      _showToast(
        summary: 'Error',
        message: 'Unable to check schedule booking.',
        color: Colors.red,
      );
    }
  }

  Future<void> _handleDeleteCourt({
    required int courtIndex,
    required CourtModel court,
  }) async {
    final scheduleController = ref.read(
      addCourtScheduleControllerProvider.notifier,
    );

    if (court.courtId == null) {
      scheduleController.removeCourtLocally(courtIndex);
      _showToast(
        summary: 'Removed',
        message: 'Court removed successfully',
        color: Colors.green,
      );
      return;
    }

    AppLoader.show(context);
    late final CourtEndDateResponse endDateResponse;
    try {
      endDateResponse = await ref
          .read(courtEndDateProvider.notifier)
          .getLastBookingDate(courtId: court.courtId!);
    } catch (_) {
      if (mounted) AppLoader.hide(context);
      if (!mounted) return;
      _showToast(
        summary: 'Error',
        message: 'Unable to check court booking.',
        color: Colors.red,
      );
      return;
    }
    if (mounted) AppLoader.hide(context);
    if (!mounted) return;

    final lastBookingDate = endDateResponse.lastBookingDate ?? '';

    // Block deletion if a FUTURE booking exists.
    if (lastBookingDate.isNotEmpty) {
      final lastDate = DateTime.tryParse(lastBookingDate);
      final todayOnly = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );
      if (lastDate != null && !lastDate.isBefore(todayOnly)) {
        _showToast(
          summary: 'Cannot Delete Court',
          message: 'Booking exists for this court until $lastBookingDate.',
          color: Colors.orange,
        );
        return;
      }
    }

    // No booking or past booking — confirm then delete.
    final confirmed = await _showDeleteCourtDialog(courtId: court.courtId!);

    if (confirmed != true) return;

    if (mounted) AppLoader.show(context);
    try {
      await ref
          .read(courtDeleteProvider.notifier)
          .deleteCourt(courtId: court.courtId!, lastDate: lastBookingDate);

      scheduleController.removeCourtLocally(courtIndex);

      if (!mounted) return;
      _showToast(
        summary: 'Deleted',
        message: 'Court deleted successfully',
        color: Colors.green,
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e
          .toString()
          .replaceAll('Exception:', '')
          .replaceAll('Exception', '')
          .trim();
      _showToast(
        summary: 'Error',
        message: msg.isNotEmpty ? msg : 'Court delete failed',
        color: Colors.red,
      );
    } finally {
      if (mounted) AppLoader.hide(context);
    }
  }

  Future<void> _handleDeleteSchedule({
    required int courtIndex,
    required int scheduleIndex,
    required CourtModel court,
    required ScheduleModel schedule,
  }) async {
    final scheduleController = ref.read(
      addCourtScheduleControllerProvider.notifier,
    );

    final slotStartDate = schedule.startDate.trim();

    // Guard: missing required data
    if (court.courtId == null && slotStartDate.isEmpty) {
      _showToast(
        summary: 'Cannot Delete',
        message: 'Court id or schedule start date is missing.',
        color: Colors.orange,
      );
      return;
    }

    // New/local schedule (never saved) — remove from UI only, no API call.
    if (court.courtId == null || slotStartDate.isEmpty) {
      scheduleController.removeScheduleLocally(
        courtIndex: courtIndex,
        scheduleIndex: scheduleIndex,
      );
      return;
    }

    // Step 1: Validate — separate catch for booking check failure.
    AppLoader.show(context);
    late final String lastBookingDate;
    try {
      final validation = await ref
          .read(courtScheduleDeleteProvider.notifier)
          .validateScheduleDelete(
            courtId: court.courtId!,
            slotStartDate: slotStartDate,
          );
      lastBookingDate = validation.lastBookingDate ?? '';
    } catch (_) {
      if (mounted) AppLoader.hide(context);
      if (!mounted) return;
      _showToast(
        summary: 'Error',
        message: 'Unable to check schedule booking.',
        color: Colors.red,
      );
      return;
    }
    if (mounted) AppLoader.hide(context);
    if (!mounted) return;

    // Case 2: Future booking exists → BLOCK deletion.
    if (lastBookingDate.isNotEmpty) {
      final lastDate = DateTime.tryParse(lastBookingDate);
      final todayOnly = DateTime(
        DateTime.now().year,
        DateTime.now().month,
        DateTime.now().day,
      );
      if (lastDate != null && !lastDate.isBefore(todayOnly)) {
        _showToast(
          summary: 'Cannot Delete Schedule',
          message: 'Booking exists until $lastBookingDate.',
          color: Colors.orange,
        );
        return;
      }
    }

    // Step 2: Delete — separate catch for delete API failure.
    if (mounted) AppLoader.show(context);
    try {
      await ref
          .read(courtScheduleDeleteProvider.notifier)
          .deleteSchedule(
            courtId: court.courtId!,
            slotStartDate: slotStartDate,
            slotEndDate: schedule.endDate,
          );

      scheduleController.removeScheduleLocally(
        courtIndex: courtIndex,
        scheduleIndex: scheduleIndex,
      );

      if (!mounted) return;
      _showToast(
        summary: 'Deleted',
        message: 'Schedule and slots deleted successfully',
        color: Colors.green,
      );
    } catch (e) {
      if (!mounted) return;
      _showToast(
        summary: 'Error',
        message: 'Schedule delete failed',
        color: Colors.red,
      );
    } finally {
      if (mounted) AppLoader.hide(context);
    }
  }

  void _showToast({
    required String summary,
    required String message,
    required Color color,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              summary,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white,
                fontSize: 13,
              ),
            ),
            Text(
              message,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _showDeleteCourtDialog({required int courtId}) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Delete Court?'),
        content: Text(
          'Court ID: $courtId\n\nAre you sure you want to delete this court?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Widget _buildCourtTabs(
    List<MapEntry<int, CourtModel>> entries,
    int selectedIndex,
  ) {
    if (entries.isEmpty) return const SizedBox.shrink();

    final bool shouldScroll = entries.length > 3;

    Widget childRow = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(entries.length, (idx) {
        final entry = entries[idx];
        final isSelected = selectedIndex == idx;
        final String tabLabel = 'Court ${entry.value.courtNumber}';

        Widget tabContent = GestureDetector(
          onTap: () {
            setState(() {
              _selectedCourtIndex = idx;
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: EdgeInsets.symmetric(
              horizontal: shouldScroll ? 20 : 0,
              vertical: 8,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF22284F)
                  : Colors.white.withOpacity(0.45),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.12),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              tabLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFF22284F),
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                fontSize: 13,
                fontFamily: 'Montserrat',
              ),
            ),
          ),
        );

        if (shouldScroll) {
          return tabContent;
        } else {
          return Expanded(child: tabContent);
        }
      }),
    );

    return Container(
      alignment: Alignment.center,
      width: double.infinity,
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF83A4D4), Color(0xFFB6FBFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: shouldScroll
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: childRow,
              )
            : childRow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final actionController = AddCourtScheduleActionController(ref);
    final branchSportsAsync = ref.watch(branchSportsProvider);
    final scheduleState = ref.watch(addCourtScheduleControllerProvider);
    final scheduleController = ref.read(
      addCourtScheduleControllerProvider.notifier,
    );

    return Scaffold(
      backgroundColor: CourtScheduleColors.pageBg,
      appBar: const CustomAppBar(
        title: AppStrings.addEditCourt,
        role: UserRole.club,
        backgroundColor: Color(0xFFEFF6FF),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEFF6FF), Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(left: 12, right: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Static action bar (always visible) ──────────────────────
              Align(
                alignment: Alignment.centerRight,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _buildPillButton(
                        label: AppStrings.export,
                        bgColor: const Color(0xFFF5EEFF),
                        textColor: const Color(0xFF8B5CF6),
                        borderColor: const Color(0xFF8B5CF6),
                        onTap: () => actionController.handleExport(context),
                      ),
                      const SizedBox(width: 8),
                      _buildPillButton(
                        label: AppStrings.import,
                        bgColor: const Color(0xFFEAF9FF),
                        textColor: const Color(0xFF0369A1),
                        borderColor: const Color(0xFF0288D1),
                        onTap: () => actionController.handleImport(context),
                      ),
                      const SizedBox(width: 8),
                      _buildPillButton(
                        label: AppStrings.cancel,
                        bgColor: Colors.white,
                        textColor: Colors.black,
                        borderColor: const Color(0xFF2D3748),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text(AppStrings.cancelled)),
                          );
                          Navigator.pop(context);
                        },
                      ),
                      const SizedBox(width: 8),
                      _buildPillButton(
                        label: AppStrings.save,
                        bgColor: const Color(0xFF232D42),
                        textColor: Colors.white,
                        borderColor: Colors.white,
                        onTap: () => branchSportsAsync.hasValue
                            ? actionController.handleSave(
                                context: context,
                                selectedBranch: selectedBranch,
                                selectedSport: selectedSport,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // ── Static search bar (always visible) ──────────────────────
              SearchMenuBar(
                controller: _searchCtrl,
                onChanged: (v) {
                  setState(() {});
                },
                onSearch: () {
                  setState(() {});
                },
              ),
              const SizedBox(height: 16),

              // ── Dynamic section: branch tabs + sport tabs + court cards ──
              branchSportsAsync.when(
                loading: () => const FullCourtScheduleShimmer(cardCount: 2),
                error: (e, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      e.toString(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ),
                data: (branchResponse) {
                  final branches = actionController.getBranches(branchResponse);

                  if (selectedBranch.isEmpty) {
                    selectedBranch = actionController.getValidSelectedBranch(
                      response: branchResponse,
                      selectedBranch: selectedBranch,
                    );
                  }

                  final sports = actionController.getSportsByBranch(
                    response: branchResponse,
                    selectedBranch: selectedBranch,
                  );

                  if (selectedSport.isEmpty) {
                    selectedSport = actionController.getValidSelectedSport(
                      sports: sports,
                      selectedSport: selectedSport,
                    );
                  }

                  if (!hasLoadedDefaultCourts &&
                      selectedBranch.isNotEmpty &&
                      selectedSport.isNotEmpty) {
                    hasLoadedDefaultCourts = true;

                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;

                      _loadCourtData(
                        branch: selectedBranch,
                        sport: selectedSport,
                        actionController: actionController,
                      );
                    });
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BranchTabsSelector(
                        branches: branches,
                        selectedBranch: selectedBranch,
                        onBranchChanged: (branch) {
                          final branchSportsValue = ref
                              .read(branchSportsProvider)
                              .value;

                          if (branchSportsValue == null) return;

                          final branchSports = actionController
                              .getSportsByBranch(
                                response: branchSportsValue,
                                selectedBranch: branch,
                              );

                          final firstSport = branchSports.isNotEmpty
                              ? branchSports.first
                              : '';

                          setState(() {
                            selectedBranch = branch;
                            selectedSport = firstSport;
                          });

                          _loadCourtData(
                            branch: selectedBranch,
                            sport: selectedSport,
                            actionController: actionController,
                          );
                        },
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFFFFFFFF),
                            width: 2.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TabSelector(
                              items: sports,
                              selectedItem: selectedSport,
                              minTabs: 4,
                              activeBgColor: const Color(0xFFEFF6FF),
                              onChanged: (sport) {
                                setState(() {
                                  selectedSport = sport;
                                });

                                _loadCourtData(
                                  branch: selectedBranch,
                                  sport: selectedSport,
                                  actionController: actionController,
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            CourtScheduleHeader(
                              onAddCourt: scheduleState.isLoading
                                  ? null
                                  : () {
                                      final updatedCourts = [
                                        ...scheduleState.courts,
                                        CourtModel.empty(
                                          courtNo:
                                              scheduleState.courts.length + 1,
                                        ),
                                      ];

                                      scheduleController.setCourts(
                                        updatedCourts,
                                      );
                                    },
                            ),
                            const SizedBox(height: 14),
                            if (scheduleState.isLoading)
                              const CourtScheduleShimmer(cardCount: 2)
                            else if (scheduleState.errorMessage != null)
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    scheduleState.errorMessage!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              )
                            else if (scheduleState.courts.isEmpty)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                    'No court schedule found',
                                    style: TextStyle(
                                      color: CourtScheduleColors.greyText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Builder(
                                builder: (context) {
                                  final filteredEntries = scheduleState.courts
                                      .asMap()
                                      .entries
                                      .where((entry) {
                                        if (_searchCtrl.text.isEmpty)
                                          return true;
                                        final query = _searchCtrl.text
                                            .toLowerCase();
                                        final court = entry.value;
                                        return court.courtNumber
                                                .toLowerCase()
                                                .contains(query) ||
                                            court.status.toLowerCase().contains(
                                              query,
                                            ) ||
                                            court.type.toLowerCase().contains(
                                              query,
                                            );
                                      })
                                      .toList();

                                  if (filteredEntries.isEmpty) {
                                    return const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(24),
                                        child: Text(
                                          'No court schedule found',
                                          style: TextStyle(
                                            color: CourtScheduleColors.greyText,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  int courtIdx = _selectedCourtIndex;
                                  if (courtIdx >= filteredEntries.length) {
                                    courtIdx = filteredEntries.length - 1;
                                  }
                                  if (courtIdx < 0) {
                                    courtIdx = 0;
                                  }

                                  final entry = filteredEntries[courtIdx];
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildCourtTabs(
                                        filteredEntries,
                                        courtIdx,
                                      ),
                                      const SizedBox(height: 16),
                                      CourtCard(
                                        courtIndex: entry.key,
                                        court: entry.value,
                                        totalCourts:
                                            scheduleState.courts.length,
                                        onChanged: () {
                                          scheduleController.setCourts([
                                            ...scheduleState.courts,
                                          ]);
                                        },
                                        onDelete:
                                            scheduleState.courts.length > 1
                                            ? () async {
                                                await _handleDeleteCourt(
                                                  courtIndex: entry.key,
                                                  court: entry.value,
                                                );
                                              }
                                            : null,
                                        onDeleteSchedule:
                                            ({
                                              required courtIndex,
                                              required scheduleIndex,
                                              required court,
                                              required schedule,
                                            }) async {
                                              await _handleDeleteSchedule(
                                                courtIndex: courtIndex,
                                                scheduleIndex: scheduleIndex,
                                                court: court,
                                                schedule: schedule,
                                              );
                                            },
                                        onAddSchedule: (court) =>
                                            _handleAddSchedule(court),
                                        onDeleteSlot:
                                            ({
                                              required court,
                                              required schedule,
                                              required dayIndex,
                                            }) => _handleDeleteSlot(
                                              court: court,
                                              schedule: schedule,
                                              dayIndex: dayIndex,
                                            ),
                                        pickDate: _pickDate,
                                        pickTime: _pickTime,
                                      ),
                                    ],
                                  );
                                },
                              ),
                            if (scheduleState.coaches.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              CoachesSection(
                                coaches: scheduleState.coaches,
                                onChanged: () {
                                  scheduleController.setCoaches([
                                    ...scheduleState.coaches,
                                  ]);
                                },
                              ),
                            ],
                            const SizedBox(height: 20),
                            AddBillingSection(
                              billing: scheduleState.billing,
                              onChanged: (updatedBilling) {
                                scheduleController.setBilling(updatedBilling);
                              },
                            ),

                            // const SizedBox(height: 20),
                            // SponsorshipSection(
                            //   sponsorships: scheduleState.offers,
                            //   onChanged: (updatedOffers) {
                            //     scheduleController.setOffers(updatedOffers);
                            //   },
                            // ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate({
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) async {
    final initialDate = _parseDate(currentValue) ?? DateTime.now();

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        final primaryNavy = AppTheme.onboardingActiveNavy;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryNavy,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: primaryNavy,
              secondaryContainer: const Color(0xFFE2E8F0),
              onSecondaryContainer: primaryNavy,
              tertiaryContainer: const Color(0xFFE2E8F0),
              onTertiaryContainer: primaryNavy,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white,
              headerBackgroundColor: primaryNavy,
              headerForegroundColor: Colors.white,
              dayStyle: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate == null) return;

    final formattedDate =
        '${pickedDate.year.toString().padLeft(4, '0')}-'
        '${pickedDate.month.toString().padLeft(2, '0')}-'
        '${pickedDate.day.toString().padLeft(2, '0')}';

    onSelected(formattedDate);
  }

  Future<void> _pickTime({
    required String currentValue,
    required ValueChanged<String> onSelected,
    String? minTime,
    String? maxTime,
    bool minInclusive = true,
    bool maxInclusive = true,
    String? title,
    String? hintText,
  }) async {
    final pickedTime = await showCourtTimePickerSheet(
      context: context,
      initialTime: currentValue,
      minTime: minTime,
      maxTime: maxTime,
      minInclusive: minInclusive,
      maxInclusive: maxInclusive,
      title: title ?? 'Select Time',
      hintText: hintText,
    );

    if (pickedTime == null) return;

    onSelected(pickedTime);
  }

  DateTime? _parseDate(String value) {
    if (value.isEmpty) return null;

    try {
      return DateTime.parse(value);
    } catch (_) {
      return null;
    }
  }

  TimeOfDay? _parseTime(String value) {
    if (value.isEmpty) return null;

    final parts = value.split(':');
    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || minute == null) return null;
    if (hour >= 24) return const TimeOfDay(hour: 0, minute: 0);

    return TimeOfDay(hour: hour, minute: minute);
  }

  Widget _buildPillButton({
    required String label,
    required Color bgColor,
    required Color textColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Montserrat',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Last Booking Modal ───────────────────────────────────────────────────────

class _LastBookingModal extends StatefulWidget {
  const _LastBookingModal({required this.lastBookingDate});

  /// Raw API date string — "YYYY-MM-DD"
  final String lastBookingDate;

  @override
  State<_LastBookingModal> createState() => _LastBookingModalState();
}

class _LastBookingModalState extends State<_LastBookingModal> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final lastDate = DateTime.tryParse(widget.lastBookingDate);
    _selectedDate = lastDate != null
        ? lastDate.add(const Duration(days: 1))
        : DateTime.now().add(const Duration(days: 1));
  }

  /// Returns the minimum selectable date (day after last booking).
  DateTime get _minDate {
    final lastDate = DateTime.tryParse(widget.lastBookingDate);
    return lastDate != null
        ? lastDate.add(const Duration(days: 1))
        : DateTime.now();
  }

  /// "YYYY-MM-DD" — returned to the caller on OK.
  String get _isoSelected =>
      '${_selectedDate.year.toString().padLeft(4, '0')}-'
      '${_selectedDate.month.toString().padLeft(2, '0')}-'
      '${_selectedDate.day.toString().padLeft(2, '0')}';

  /// "May 17, 2027" — shown in the UI.
  String _friendly(DateTime d) {
    const months = [
      '',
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
    return '${months[d.month]} ${d.day}, ${d.year}';
  }

  Future<void> _openPicker() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: _minDate,
      lastDate: DateTime(2100),
      helpText: 'Select new schedule start date',
      confirmText: 'SELECT',
      cancelText: 'CANCEL',
      builder: (context, child) {
        final primaryNavy = AppTheme.onboardingActiveNavy;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: primaryNavy,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: primaryNavy,
              secondaryContainer: const Color(0xFFE2E8F0),
              onSecondaryContainer: primaryNavy,
              tertiaryContainer: const Color(0xFFE2E8F0),
              onTertiaryContainer: primaryNavy,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: Colors.white,
              headerBackgroundColor: primaryNavy,
              headerForegroundColor: Colors.white,
              dayStyle: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final lastDate = DateTime.tryParse(widget.lastBookingDate);
    final lastFriendly = lastDate != null
        ? _friendly(lastDate)
        : widget.lastBookingDate;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Icon + title row ───────────────────────────────────────
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.event_busy_rounded,
                    color: Color(0xFF2563EB),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Existing Booking Found',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // ── Body message ──────────────────────────────────────────
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF475569),
                  height: 1.55,
                ),
                children: [
                  const TextSpan(
                    text:
                        'There are already bookings made for your court schedule. '
                        'The last booking is used for ',
                  ),
                  TextSpan(
                    text: lastFriendly,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                  const TextSpan(
                    text: '.\n\nDo you want to apply the schedule change from?',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Date picker button ────────────────────────────────────
            GestureDetector(
              onTap: _openPicker,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF2563EB),
                    width: 1.4,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_month_rounded,
                      size: 20,
                      color: Color(0xFF2563EB),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'New schedule start date',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _friendly(_selectedDate),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.edit_calendar_rounded,
                      size: 18,
                      color: Color(0xFF2563EB),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ── Action buttons ────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context, _isoSelected),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'OK',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

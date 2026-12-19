import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/bookings/controllers/booking_controller.dart';
import 'package:smart_sports/bookings/providers/booking_provider.dart';
import 'package:smart_sports/bookings/services/reservation_timer_manager.dart';
import 'package:smart_sports/bookings/widgets/common_slot_widgets.dart';
import 'package:smart_sports/bookings/widgets/sub_widgets/booking_screen_components.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/common/models/club_item.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/main.dart';
import 'package:smart_sports/shared/widgets/booking_step_bar.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/role_sidebar_theme.dart';

import '../../auth/providers/auth_provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_strings.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/network/network_client.dart';
import '../../role_specific/common/role_router.dart';
import '../models/full_slots_response_model.dart';
import '../models/repeated_slots_response_model.dart';
import '../models/schedule_response_model.dart';
import 'coach_list_screen.dart';
import 'player_list_screen.dart';

class SelectedBundleReviewScreen extends ConsumerStatefulWidget {
  final DateTime selectedDate;
  final ClubItem club;
  final Sport selectedSport;
  final List<CourtModel> courts;
  final Map<String, dynamic> bookingRequestData;
  final UserRole? role;

  const SelectedBundleReviewScreen({
    super.key,
    required this.selectedDate,
    required this.club,
    required this.selectedSport,
    required this.courts,
    required this.bookingRequestData,
    this.role,
  });

  @override
  ConsumerState<SelectedBundleReviewScreen> createState() =>
      _SelectedBundleReviewScreenState();
}

class _SelectedBundleReviewScreenState
    extends ConsumerState<SelectedBundleReviewScreen> {
  bool _allowGuests = false;
  int _guestCount = 0;
  bool _isReserving = false;

  String _formatDateKey(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  String _formatSlotTimeForApi(String slot) {
    if (slot.isEmpty) return slot;
    if (!slot.contains('-')) return slot;
    final parts = slot.split('-');
    if (parts.length != 2) return slot;

    String formatPart(String part) {
      part = part.trim();
      if (part.length == 4 && !part.contains(':')) {
        return '${part.substring(0, 2)}:${part.substring(2, 4)}:00';
      }
      if (part.length == 5 && part.contains(':')) {
        return '$part:00';
      }
      return part;
    }

    return '${formatPart(parts[0])}-${formatPart(parts[1])}';
  }

  int _getUnavailableCountLocal(FullSlotsCategoryModel? category) {
    if (category == null) return 0;
    final total = category.noOfSlots ?? 0;
    final available = category.availableNoOfSlots ?? 0;
    if (total > 0) return total - available;

    final slots = category.slots ?? [];
    if (slots.isEmpty) return 0;
    final availableCount = slots.where((slot) {
      return slot.isAvailable == true &&
          slot.isBooked != true &&
          slot.isReserved != true;
    }).length;
    return slots.length - availableCount;
  }

  bool _isCoachSelectedForEverySlot(SelectedClubBookingState state) {
    if (state.isMultipleSlot) {
      final slotsResponse = state.slotsResponse;
      if (slotsResponse == null) return true;

      final List<({String courtLabel, String category})> activeDropdowns = [];

      void extractGroupedItems(SlotGroupResponseModel? group, String category) {
        for (final statusEntry in [
          ('available', group?.available ?? <SlotGroupModel>[]),
          ('waiting', group?.waiting ?? <SlotGroupModel>[]),
        ]) {
          final status = statusEntry.$1;
          if (status == 'waiting')
            continue; // Don't require coach for waitlisted slots

          final groups = statusEntry.$2;
          for (final g in groups) {
            for (final slot in g.slots ?? <SlotAmountApiModel>[]) {
              final courtId = slot.courtId ?? 0;
              final key =
                  '${category}_${status}_${courtId}_${slot.perSlotAmt ?? 0}';
              if (state.selectedSummarySlots.contains(key)) {
                final courtName =
                    widget.courts.where((c) => c.id == courtId).map((c) {
                      final name = c.courtName;
                      final hasRealName =
                          name != null &&
                          name.isNotEmpty &&
                          double.tryParse(name) == null;
                      return '${AppStrings.courtLabel} ${hasRealName ? name : (c.courtNo ?? c.id)}';
                    }).firstOrNull ??
                    'Court $courtId';

                final alreadyExists = activeDropdowns.any(
                  (d) => d.courtLabel == courtName && d.category == category,
                );
                if (!alreadyExists) {
                  activeDropdowns.add((
                    courtLabel: courtName,
                    category: category,
                  ));
                }
              }
            }
          }
        }
      }

      extractGroupedItems(slotsResponse.general, 'general');
      extractGroupedItems(slotsResponse.privilege, 'privilege');

      for (final dropdown in activeDropdowns) {
        final category = dropdown.category;
        final slotTitle = '${dropdown.courtLabel} | $category';
        final prefix = '${_formatDateKey(state.selectedDate)}|$slotTitle|';
        final hasCoach = state.selectedCoaches.entries.any(
          (entry) => entry.key.startsWith(prefix) && entry.value == true,
        );
        if (!hasCoach) {
          return false;
        }
      }
      return true;
    } else if (state.hasGeneralOrPrivilegeSelection) {
      final displayDate = state.selectedDate;
      for (var court in widget.courts) {
        final genBundles = SlotBundleModel.generateBundles(
          courts: [court],
          getSlots: getGeneralSlotsExcludingPrivilege,
          selectedBundlesMap: state.selectedGeneralBundles,
        );
        final privBundles = SlotBundleModel.generateBundles(
          courts: [court],
          getSlots: (c) => c.privilegeSlots ?? [],
          selectedBundlesMap: state.selectedPrivilegeBundles,
        );

        final selectedGen = (genBundles[0] ?? const <SlotBundleModel>[])
            .where((SlotBundleModel bundle) => bundle.isSelected)
            .toList();
        final selectedPriv = (privBundles[0] ?? const <SlotBundleModel>[])
            .where((SlotBundleModel bundle) => bundle.isSelected)
            .toList();

        final allSelected = [...selectedGen, ...selectedPriv];
        final courtNo = court.courtNo;
        if (courtNo != null) {
          final allTimesSet = <String>{};

          for (final slot in getGeneralSlotsExcludingPrivilege(court)) {
            final time = slot.slot;
            if (time != null &&
                time.isNotEmpty &&
                !slot.isNotAvailableSlot &&
                state.selectedGeneralSlots['${courtNo}_$time'] == true) {
              allTimesSet.add(time);
            }
          }
          for (final slot
              in court.privilegeSlots ?? const <BookingSlotModel>[]) {
            final time = slot.slot;
            if (time != null &&
                time.isNotEmpty &&
                !slot.isNotAvailableSlot &&
                state.selectedPrivilegeSlots['${courtNo}_$time'] == true) {
              allTimesSet.add(time);
            }
          }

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
                if (!first.isNotAvailableSlot &&
                    (first.slot ?? '').isNotEmpty) {
                  allTimesSet.add(first.slot!);
                }
                if (startIndex + 1 < sortedSlots.length) {
                  final second = sortedSlots[startIndex + 1];
                  if (!second.isNotAvailableSlot &&
                      (second.slot ?? '').isNotEmpty) {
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

          if (allSelected.isNotEmpty) {
            processBundles(
              selectedGen,
              getGeneralSlotsExcludingPrivilege(court),
            );
            processBundles(selectedPriv, court.privilegeSlots ?? []);
          }

          if (allTimesSet.isEmpty) {
            continue;
          }

          for (final time in allTimesSet) {
            final slot =
                <BookingSlotModel>[
                  ...(court.generalSlots ?? []),
                  ...(court.privilegeSlots ?? []),
                ].firstWhere(
                  (s) => s.slot == time,
                  orElse: () => BookingSlotModel(),
                );
            if ((slot.status ?? 0) != 0) {
              continue; // Skip coach validation for not available (waitlist) slots
            }

            final prefix =
                '${_formatDateKey(displayDate)}|${AppStrings.courtLabel} $courtNo | ${_formatDateKey(displayDate)} | $time|';
            final hasCoach = state.selectedCoaches.entries.any(
              (entry) => entry.key.startsWith(prefix) && entry.value == true,
            );
            if (!hasCoach) {
              return false;
            }
          }
        }
      }
      return true;
    } else {
      final bool isFullSlot =
          state.selectedFullSlotCourts.isNotEmpty &&
          state.selectedSlotType != null;

      if (isFullSlot) {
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

        final datesToCheck = displayDates.isNotEmpty
            ? displayDates
            : [state.selectedDate];

        // Reconstruct provider parameters for retrieving data
        final String requestDatesStr;
        if (state.selectedFullSlotsDates != null) {
          requestDatesStr = state.selectedFullSlotsDates!;
        } else {
          requestDatesStr = DateFormat('yyyy-MM-dd').format(state.selectedDate);
        }
        final requestWeeksStr = state.selectedFullSlotsWeekNo.toString();

        final String requestMonthsStr;
        if (state.isFullSlotsMonthSelectMode &&
            state.selectedMonthlyDates.isNotEmpty) {
          requestMonthsStr = state.selectedMonthlyDates
              .map((d) => DateFormat('yyyy-MM').format(d))
              .join(',');
        } else if (state.selectedFullSlotsMonth != null) {
          requestMonthsStr = state.selectedFullSlotsMonth!;
        } else {
          requestMonthsStr = DateFormat('yyyy-MM').format(state.selectedDate);
        }

        final providerParams = (
          sportId: widget.selectedSport.id,
          branchId: widget.club.id,
          dates: requestDatesStr,
          weeks: requestWeeksStr,
          months: requestMonthsStr,
        );

        for (final date in datesToCheck) {
          for (final courtLabel in state.selectedFullSlotCourts) {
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
            if (courtModel != null) {
              // Retrieve full slots data to check unavailable count
              final fullSlotsResponse = ref
                  .read(fullSlotsDataProvider(providerParams))
                  .value;
              final fullSlotsList = fullSlotsResponse?.fullSlots;
              if (fullSlotsList != null) {
                final courtFullSlots = fullSlotsList.firstWhere(
                  (c) =>
                      c.courtId == courtModel!.id ||
                      c.courtNo.toString() == courtModel.courtNo.toString(),
                  orElse: () => CourtFullSlotsModel(),
                );
                final category = _getSelectedCategoryLocal(
                  courtFullSlots,
                  state.selectedSlotType,
                );
                if (category != null &&
                    _getUnavailableCountLocal(category) > 0) {
                  continue; // Skip coach selection check for waitlisted full slot booking
                }
              }

              final prefix =
                  'full_slot_${_formatDateKey(date)}_${courtModel.id}_${state.selectedSlotType}_';
              final hasCoach = state.selectedCoaches.entries.any(
                (entry) => entry.key.startsWith(prefix) && entry.value == true,
              );
              if (!hasCoach) {
                return false;
              }
            } else {
              return false;
            }
          }
        }
      }
      return true;
    }
  }

  List<int> _getSelectedCoachIds(
    SelectedClubBookingState state,
    List<CourtModel> courts,
  ) {
    final Set<int> coachIds = {};
    print(
      'DEBUG _getSelectedCoachIds: state.selectedCoaches = ${state.selectedCoaches}',
    );
    for (final entry in state.selectedCoaches.entries) {
      if (entry.value != true) continue;
      final key = entry.key;
      print('DEBUG _getSelectedCoachIds processing key: "$key"');
      if (key.startsWith('full_slot_')) {
        final lastPart = key.split('_').last;
        final coachId = int.tryParse(lastPart);
        print(
          'DEBUG _getSelectedCoachIds full_slot lastPart: "$lastPart" parsed: $coachId',
        );
        if (coachId != null && coachId != 0) {
          coachIds.add(coachId);
        }
      } else {
        final parts = key.split('|');
        print('DEBUG _getSelectedCoachIds parts: $parts');
        if (parts.length >= 3) {
          final coachName = parts.last.trim().toLowerCase();
          print('DEBUG _getSelectedCoachIds resolved coachName: "$coachName"');
          bool found = false;
          for (final court in courts) {
            final allSlots = [...?court.generalSlots, ...?court.privilegeSlots];
            for (final slot in allSlots) {
              for (final coach in slot.coaches ?? []) {
                if (coach.coachName?.trim().toLowerCase() == coachName) {
                  final id = coach.coachId ?? coach.userId;
                  print(
                    'DEBUG _getSelectedCoachIds found in court slot coach: ${coach.coachName} ID: $id',
                  );
                  if (id != null) {
                    coachIds.add(id);
                    found = true;
                  }
                }
              }
            }
          }
          if (!found && state.slotsResponse?.schedules != null) {
            for (final schedule in state.slotsResponse!.schedules!) {
              if (schedule.courts != null) {
                for (final court in schedule.courts!) {
                  final allSlots = [
                    ...?court.generalSlots,
                    ...?court.privilegeSlots,
                  ];
                  for (final slot in allSlots) {
                    for (final coach in slot.coaches ?? []) {
                      if (coach.coachName?.trim().toLowerCase() == coachName) {
                        final id = coach.coachId ?? coach.userId;
                        print(
                          'DEBUG _getSelectedCoachIds found in schedule slot coach: ${coach.coachName} ID: $id',
                        );
                        if (id != null) {
                          coachIds.add(id);
                          found = true;
                        }
                      }
                    }
                  }
                }
              }
            }
          }
          if (!found && state.slotsResponse != null) {
            void searchSlotGroups(dynamic group) {
              if (group == null || found) return;
              final available = group.available as List<dynamic>?;
              final waiting = group.waiting as List<dynamic>?;
              for (final groupList in [available, waiting]) {
                if (groupList == null) continue;
                for (final g in groupList) {
                  final slots = g.slots as List<dynamic>?;
                  if (slots == null) continue;
                  for (final slot in slots) {
                    final coaches = slot.coaches as List<dynamic>?;
                    if (coaches == null) continue;
                    for (final c in coaches) {
                      final name =
                          (c is RepeatedCoachDataModel
                                  ? c.coachFullName
                                  : (c.coachName ?? ''))
                              .toString()
                              .trim()
                              .toLowerCase();
                      if (name == coachName) {
                        final id = c is RepeatedCoachDataModel
                            ? (c.coachId ?? c.user?.userId)
                            : (c.coachId ?? c.userId);
                        if (id != null) {
                          print(
                            'DEBUG _getSelectedCoachIds found in repeated slots coach: $name ID: $id',
                          );
                          coachIds.add(id);
                          found = true;
                          return;
                        }
                      }
                    }
                  }
                }
              }
            }

            searchSlotGroups(state.slotsResponse?.general);
            searchSlotGroups(state.slotsResponse?.privilege);
          }
          if (!found && state.coaches != null) {
            for (final coach in state.coaches!) {
              if (coach.name.trim().toLowerCase() == coachName) {
                print(
                  'DEBUG _getSelectedCoachIds found in state.coaches: ${coach.name} ID: ${coach.id}',
                );
                coachIds.add(coach.id);
              }
            }
          }
        }
      }
    }
    print('DEBUG _getSelectedCoachIds returned coachIds: $coachIds');
    return coachIds.toList();
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = widget.selectedDate;
    final club = widget.club;
    final selectedSport = widget.selectedSport;
    final courts = widget.courts;
    final role = widget.role;
    final sidebarRole = role;
    final state = ref.watch(
      selectedClubBookingControllerProvider(selectedDate),
    );
    final controller = ref.read(
      selectedClubBookingControllerProvider(selectedDate).notifier,
    );

    final String requestDatesStr;
    if (state.selectedFullSlotsDates != null) {
      requestDatesStr = state.selectedFullSlotsDates!;
    } else {
      requestDatesStr = DateFormat('yyyy-MM-dd').format(state.selectedDate);
    }
    final requestWeeksStr = state.selectedFullSlotsWeekNo.toString();

    final String requestMonthsStr;
    if (state.isFullSlotsMonthSelectMode &&
        state.selectedMonthlyDates.isNotEmpty) {
      requestMonthsStr = state.selectedMonthlyDates
          .map((d) => DateFormat('yyyy-MM').format(d))
          .join(',');
    } else if (state.selectedFullSlotsMonth != null) {
      requestMonthsStr = state.selectedFullSlotsMonth!;
    } else {
      requestMonthsStr = DateFormat('yyyy-MM').format(state.selectedDate);
    }

    final providerParams = (
      sportId: selectedSport.id,
      branchId: club.id,
      dates: requestDatesStr,
      weeks: requestWeeksStr,
      months: requestMonthsStr,
    );

    final fullSlotsResponseAsync = ref.watch(
      fullSlotsDataProvider(providerParams),
    );

    return Scaffold(
      backgroundColor: AppTheme.appBarBackground,
      appBar: CustomAppBar(
        title: 'Selected Slots',
        role: role,
        backgroundColor: AppTheme.appBarBackground,
        uppercaseTitle: false,
      ),
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.only(
                          top: 20.h,
                          left: 14.w,
                          right: 14.w,
                          bottom: 20.h,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: fullSlotsResponseAsync.when(
                            loading: () => _buildReviewSelectionShimmer(
                              MediaQuery.of(context).size.height,
                            ),
                            error: (error, stack) {
                              debugPrint(
                                '❌ [SelectedBundleReviewScreen] fullSlotsDataProvider error: $error\n$stack',
                              );
                              return _buildFullSlotsErrorBox();
                            },
                            data: (fullSlotsResponse) {
                              final fullSlots = fullSlotsResponse.fullSlots;

                              if (_isFullSlotsEmpty(fullSlots)) {
                                debugPrint(
                                  '⚠️ [SelectedBundleReviewScreen] fullSlots is empty for params: $providerParams',
                                );
                                return _buildFullSlotsErrorBox();
                              }

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SelectedSlotsSection(
                                    state: state,
                                    controller: controller,
                                    courts: courts,
                                    fullSlotsData: fullSlots,
                                    isExpanded: true,
                                  ),
                                  SizedBox(height: 12.h),
                                  GuestSeatingCard(
                                    maxCapacity: 100,
                                    initialAllowGuests: _allowGuests,
                                    initialGuestsCount: _guestCount,
                                    onAllowGuestsChanged: (value) {
                                      setState(() {
                                        _allowGuests = value;
                                        if (!value) {
                                          _guestCount = 0;
                                        }
                                      });
                                    },
                                    onGuestsCountChanged: (value) {
                                      setState(() {
                                        _guestCount = value;
                                      });
                                    },
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!fullSlotsResponseAsync.isLoading)
                  Container(
                    color: AppTheme.appBarBackground,
                    child: _buildBookingStepBar(context, state, providerParams),
                  ),
              ],
            ),
            if (_isReserving)
              Positioned.fill(
                child: Container(
                  color: Colors.black54,
                  child: Center(
                    child: Card(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(24.r),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                role != null
                                    ? (RoleSidebarThemes.of(role).background
                                              as LinearGradient)
                                          .colors
                                          .first
                                    : const Color(0xFF007BFF),
                              ),
                            ),
                            SizedBox(height: 16.h),
                            Text(
                              'Reserving slots...',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                                fontSize: 14.sp,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ), // Close SafeArea
    ); // Close Scaffold
  }

  Widget _buildBookingStepBar(
    BuildContext context,
    SelectedClubBookingState state,
    dynamic providerParams,
  ) {
    final role = widget.role;
    return Container(
      color: Colors.transparent,
      padding: EdgeInsets.fromLTRB(0.w, 8.h, 0.w, 12.h),
      child: BookingStepBar(
        role: role,
        isNextActive: !_isReserving,
        onCancel: _isReserving ? () {} : () => Navigator.of(context).pop(),
        onPrevious: _isReserving ? () {} : () => Navigator.of(context).pop(),
        onNext: _isReserving
            ? () {}
            : () async {
                setState(() {
                  _isReserving = true;
                });

                try {
                  final payload = _buildReserveSlotsPayload(state);
                  final consolidatedPayload = _consolidateSelectedSlots(
                    payload,
                  );
                  final client = NetworkClient();
                  final response = await client.post(
                    ApiEndpoints.getReserveSlotsUrl(),
                    body: _stripUiOnlyKeys(consolidatedPayload),
                  );

                  if (response.success) {
                    ReservationTimerManager().registerReservation(
                      _stripUiOnlyKeys(consolidatedPayload),
                    );
                    if (context.mounted) {
                      scaffoldMessengerKey.currentState?.showSnackBar(
                        SnackBar(
                          content: Text(
                            response.message.isNotEmpty
                                ? response.message
                                : 'Slots reserved successfully!',
                            style: GoogleFonts.poppins(),
                          ),
                          backgroundColor: Colors.green,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.r),
                          ),
                        ),
                      );
                      final List<String> extractedSlots = [];
                      if (consolidatedPayload['selected_slotes'] is List) {
                        for (final item
                            in consolidatedPayload['selected_slotes']) {
                          final times = item['slot_time'] as List?;
                          if (times != null) {
                            for (final t in times) {
                              if (t is Map && t['slot_time'] != null) {
                                extractedSlots.add(t['slot_time'].toString());
                              }
                            }
                          }
                        }
                      } else if (consolidatedPayload['selected_slotes']
                          is Map) {
                        final slMap =
                            consolidatedPayload['selected_slotes'] as Map;
                        final av = slMap['available'] as List?;
                        if (av != null) {
                          for (final item in av) {
                            if (item is Map && item['slot_time'] != null) {
                              extractedSlots.add(item['slot_time'].toString());
                            }
                          }
                        }
                        final wt = slMap['waiting'] as List?;
                        if (wt != null) {
                          for (final item in wt) {
                            if (item is Map && item['slot_time'] != null) {
                              extractedSlots.add(item['slot_time'].toString());
                            }
                          }
                        }
                      }

                      final bool isFullSlot =
                          state.selectedFullSlotCourts.isNotEmpty &&
                          state.selectedSlotType != null;
                      if (extractedSlots.isEmpty && isFullSlot) {
                        final fullSlotsResponse = ref
                            .read(fullSlotsDataProvider(providerParams))
                            .value;
                        final fullSlots = fullSlotsResponse?.fullSlots;
                        if (fullSlots != null) {
                          final Set<String> fullSlotTimes = {};
                          for (final courtLabel
                              in state.selectedFullSlotCourts) {
                            CourtModel? courtModel;
                            final courtIdentifier = courtLabel.replaceFirst(
                              '${AppStrings.courtLabel} ',
                              '',
                            );
                            for (final c in widget.courts) {
                              final cId =
                                  (c.courtNo?.toString()) ??
                                  c.courtName ??
                                  c.id?.toString();
                              if (cId?.toLowerCase() ==
                                  courtIdentifier.toLowerCase()) {
                                courtModel = c;
                                break;
                              }
                            }
                            if (courtModel != null) {
                              final courtFullSlots = fullSlots.firstWhere(
                                (c) =>
                                    c.courtId == courtModel!.id ||
                                    c.courtNo.toString() ==
                                        courtModel.courtNo.toString(),
                                orElse: () => CourtFullSlotsModel(),
                              );
                              final category = _getSelectedCategoryLocal(
                                courtFullSlots,
                                state.selectedSlotType,
                              );
                              if (category != null) {
                                if (category.slots != null) {
                                  for (final slotItem in category.slots!) {
                                    final slotTime = slotItem.slotTime;
                                    if (slotTime != null &&
                                        slotTime.contains('-')) {
                                      final times = slotTime.split('-');
                                      if (times.length == 2) {
                                        final start = times[0].trim();
                                        final end = times[1].trim();
                                        final formattedStart =
                                            start.split(':').length == 2
                                            ? '$start:00'
                                            : start;
                                        final formattedEnd =
                                            end.split(':').length == 2
                                            ? '$end:00'
                                            : end;
                                        fullSlotTimes.add(
                                          '$formattedStart-$formattedEnd',
                                        );
                                      }
                                    }
                                  }
                                }
                                if (category.days != null) {
                                  for (final dayCategory in category.days!) {
                                    if (dayCategory.slots != null) {
                                      for (final slotItem
                                          in dayCategory.slots!) {
                                        final slotTime = slotItem.slotTime;
                                        if (slotTime != null &&
                                            slotTime.contains('-')) {
                                          final times = slotTime.split('-');
                                          if (times.length == 2) {
                                            final start = times[0].trim();
                                            final end = times[1].trim();
                                            final formattedStart =
                                                start.split(':').length == 2
                                                ? '$start:00'
                                                : start;
                                            final formattedEnd =
                                                end.split(':').length == 2
                                                ? '$end:00'
                                                : end;
                                            fullSlotTimes.add(
                                              '$formattedStart-$formattedEnd',
                                            );
                                          }
                                        }
                                      }
                                    }
                                  }
                                }
                              }
                            }
                          }
                          extractedSlots.addAll(fullSlotTimes);
                        }
                      }

                      final List<String> slotsToPass = extractedSlots.isNotEmpty
                          ? extractedSlots
                          : (state.selectedTime != null
                                ? [state.selectedTime!]
                                : const ['03:00:00-03:30:00']);

                      final selectedCoachIds = _getSelectedCoachIds(
                        state,
                        widget.courts,
                      );

                      debugPrint(
                        '==================================================',
                      );
                      debugPrint(
                        '🚀 [SelectedBundleReviewScreen] NAVIGATING TO NEXT SCREEN',
                      );
                      debugPrint('Selected Slots to Pass: $slotsToPass');
                      debugPrint('Consolidated Payload selected_slotes:');
                      final rawSlots = consolidatedPayload['selected_slotes'];
                      if (rawSlots is List) {
                        for (var i = 0; i < rawSlots.length; i++) {
                          final s = rawSlots[i];
                          debugPrint(
                            '  [Slot #$i] Court: ${s['court_no']} | Date: ${s['slot_date']} | Times: ${s['slot_time']} | isWaiting: ${s['is_waiting']} | isPrivilege: ${s['is_privilege']}',
                          );
                        }
                      } else {
                        debugPrint('  $rawSlots');
                      }
                      debugPrint(
                        '==================================================',
                      );

                      if (selectedCoachIds.isEmpty) {
                        final updatedPayload = Map<String, dynamic>.from(
                          consolidatedPayload,
                        );
                        updatedPayload['no_coach'] = 0;
                        updatedPayload['no_coach_request'] = 0;
                        updatedPayload['is_local_coaches_allowed'] = 0;
                        updatedPayload['selected_coaches'] = [];

                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => PlayerListScreen(
                              selectedClub: widget.club.clubName,
                              branchId: widget.club.id,
                              sportId: widget.selectedSport.id,
                              date: DateFormat(
                                'yyyy-MM-dd',
                              ).format(state.selectedDate),
                              slots: slotsToPass,
                              role: widget.role ?? UserRole.member,
                              bookingRequestData: updatedPayload,
                              isFirstCheckoutScreen: true,
                              hasCoachSelected: false,
                            ),
                          ),
                        );
                      } else {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => CoachListScreen(
                              selectedClub: widget.club.clubName,
                              branchId: widget.club.id,
                              sportId: widget.selectedSport.id,
                              date: DateFormat(
                                'yyyy-MM-dd',
                              ).format(state.selectedDate),
                              slots: slotsToPass,
                              role: widget.role ?? UserRole.member,
                              bookingRequestData: consolidatedPayload,
                              sportName: widget.selectedSport.sportsName,
                              selectedCoachIds: selectedCoachIds,
                              initialCoaches: state.coaches,
                            ),
                          ),
                        );
                      }
                    }
                  } else {
                    throw ApiException(
                      message: response.message.isNotEmpty
                          ? response.message
                          : 'Failed to reserve slots. Please try again.',
                      statusCode: response.statusCode ?? 400,
                    );
                  }
                } catch (e) {
                  String errMsg = 'Failed to reserve slots. Please try again.';
                  if (e is ApiException) {
                    errMsg = e.message;
                  } else if (e is Exception) {
                    errMsg = e.toString().replaceAll('Exception: ', '');
                  }
                  if (context.mounted) {
                    scaffoldMessengerKey.currentState?.showSnackBar(
                      SnackBar(
                        content: Text(errMsg, style: GoogleFonts.poppins()),
                        backgroundColor: Colors.red,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                      ),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() {
                      _isReserving = false;
                    });
                  }
                }
              },
        showPrevious: false,
      ),
    );
  }

  Map<String, dynamic> _consolidateSelectedSlots(Map<String, dynamic> payload) {
    final cleanPayload = Map<String, dynamic>.from(payload);
    final rawSlots = cleanPayload['selected_slotes'];

    if (rawSlots is List) {
      // ── Single-slot / Full-slot path: consolidate duplicates ─────────────
      final Map<String, Map<String, dynamic>> consolidated = {};
      for (final item in rawSlots) {
        if (item is Map) {
          final courtId =
              int.tryParse(item['court_id']?.toString() ?? '0') ?? 0;
          final slotDate = item['slot_date']?.toString() ?? '';
          final isWaitingVal = item['isWaiting'] ?? item['is_waiting'] ?? false;
          final key = '${courtId}_${slotDate}_$isWaitingVal';
          if (courtId > 0) {
            if (!consolidated.containsKey(key)) {
              consolidated[key] = Map<String, dynamic>.from(item);
            } else {
              final existing = consolidated[key]!;
              final itemNoSlots =
                  int.tryParse(item['no_slots']?.toString() ?? '0') ?? 0;
              final itemTotalAmt =
                  int.tryParse(item['total_amt']?.toString() ?? '0') ?? 0;
              final itemDiscountAmt =
                  double.tryParse(item['discount_amt']?.toString() ?? '0.0') ??
                  0.0;

              if (item['slot_time'] is List) {
                final List existingSlotTimes = List.from(
                  existing['slot_time'] ?? [],
                );
                final List newSlotTimes = List.from(item['slot_time']);

                final existingTimesSet = existingSlotTimes
                    .map(
                      (s) => (s is Map) ? s['slot_time']?.toString() ?? '' : '',
                    )
                    .toSet();

                int addedSlots = 0;
                for (final ns in newSlotTimes) {
                  if (ns is Map) {
                    final timeStr = ns['slot_time']?.toString() ?? '';
                    if (timeStr.isNotEmpty &&
                        !existingTimesSet.contains(timeStr)) {
                      existingSlotTimes.add(ns);
                      existingTimesSet.add(timeStr);
                      addedSlots++;
                    }
                  }
                }
                existing['slot_time'] = existingSlotTimes;

                if (itemNoSlots > 0 && addedSlots > 0) {
                  final existingNoSlots =
                      int.tryParse(existing['no_slots']?.toString() ?? '0') ??
                      0;
                  existing['no_slots'] = existingNoSlots + addedSlots;

                  final existingTotalAmt =
                      int.tryParse(existing['total_amt']?.toString() ?? '0') ??
                      0;
                  final amountToAdd = (itemTotalAmt / itemNoSlots) * addedSlots;
                  existing['total_amt'] =
                      existingTotalAmt + amountToAdd.toInt();

                  final existingDiscountAmt =
                      double.tryParse(
                        existing['discount_amt']?.toString() ?? '0.0',
                      ) ??
                      0.0;
                  final discountToAdd =
                      (itemDiscountAmt / itemNoSlots) * addedSlots;
                  existing['discount_amt'] =
                      existingDiscountAmt + discountToAdd;
                }
              } else {
                final existingNoSlots =
                    int.tryParse(existing['no_slots']?.toString() ?? '0') ?? 0;
                existing['no_slots'] = existingNoSlots + itemNoSlots;

                final existingTotalAmt =
                    int.tryParse(existing['total_amt']?.toString() ?? '0') ?? 0;
                existing['total_amt'] = existingTotalAmt + itemTotalAmt;

                final existingDiscountAmt =
                    double.tryParse(
                      existing['discount_amt']?.toString() ?? '0.0',
                    ) ??
                    0.0;
                existing['discount_amt'] =
                    existingDiscountAmt + itemDiscountAmt;
              }
            }
          }
        }
      }
      if (consolidated.isNotEmpty) {
        cleanPayload['selected_slotes'] = consolidated.values.map((item) {
          final copy = Map<String, dynamic>.from(item);
          if (copy['slot_time'] is List) {
            final sortedTimes = List.from(copy['slot_time'] as List)
              ..sort((a, b) {
                final aStr = (a is Map) ? (a['slot_time']?.toString() ?? '') : '';
                final bStr = (b is Map) ? (b['slot_time']?.toString() ?? '') : '';
                return aStr.compareTo(bStr);
              });
            copy['slot_time'] = sortedTimes;
          }
          return copy;
        }).toList();
      }
    }
    return cleanPayload;
  }

  Map<String, dynamic> _stripUiOnlyKeys(Map<String, dynamic> payload) {
    final cleanPayload = Map<String, dynamic>.from(payload);

    // ── Strip internal/UI-only top-level keys ──────────────────────────────
    cleanPayload.remove('_requestDatesStr');
    cleanPayload.remove('_requestWeeksStr');
    cleanPayload.remove('_requestMonthsStr');

    final String? slotType = payload['slot_type']?.toString();
    final bool isFullSlotPayload =
        slotType == 'full_day' ||
        slotType == 'full_week' ||
        slotType == 'full_month';

    // ── Helper: strip internal keys from a single slot-item ───────────────
    Map<String, dynamic> cleanSlotItem(Map<String, dynamic> item) {
      final copy = Map<String, dynamic>.from(item);
      if (isFullSlotPayload) {
        final allowedKeys = {
          'court_id',
          'is_privilege',
          'per_slot_amt',
          'no_guest_inviting',
        };
        copy.removeWhere((key, value) => !allowedKeys.contains(key));
      } else {
        copy.remove('court_no'); // UI display key, not needed by API
        copy.remove('isWaiting'); // Flutter-side flag, redundant in payload
        copy.remove('is_waiting'); // same
      }
      return copy;
    }

    final rawSlots = cleanPayload['selected_slotes'];

    if (rawSlots is List) {
      cleanPayload['selected_slotes'] = rawSlots
          .whereType<Map<String, dynamic>>()
          .map(cleanSlotItem)
          .toList();
    } else if (rawSlots is Map) {
      final available = rawSlots['available'];
      final waiting = rawSlots['waiting'];
      cleanPayload['selected_slotes'] = {
        'available': (available is List)
            ? available
                  .whereType<Map<String, dynamic>>()
                  .map(cleanSlotItem)
                  .toList()
            : <Map<String, dynamic>>[],
        'waiting': (waiting is List)
            ? waiting
                  .whereType<Map<String, dynamic>>()
                  .map(cleanSlotItem)
                  .toList()
            : <Map<String, dynamic>>[],
      };
    }

    return cleanPayload;
  }

  Map<String, dynamic> _buildReserveSlotsPayload(
    SelectedClubBookingState state,
  ) {
    final payload = Map<String, dynamic>.from(widget.bookingRequestData);

    // Clean and convert IDs to integers
    if (payload.containsKey('user_id') && payload['user_id'] != null) {
      payload['user_id'] =
          int.tryParse(payload['user_id'].toString()) ??
          ref.read(userIdProvider) ??
          0;
    } else {
      payload['user_id'] = ref.read(userIdProvider) ?? 0;
    }
    if (payload.containsKey('sport_id') && payload['sport_id'] != null) {
      payload['sport_id'] =
          int.tryParse(payload['sport_id'].toString()) ??
          widget.selectedSport.id;
    } else {
      payload['sport_id'] = widget.selectedSport.id;
    }
    if (payload.containsKey('branch_id') && payload['branch_id'] != null) {
      payload['branch_id'] =
          int.tryParse(payload['branch_id'].toString()) ?? widget.club.id;
    } else {
      payload['branch_id'] = widget.club.id;
    }

    final bool isFullSlot =
        state.selectedFullSlotCourts.isNotEmpty &&
        state.selectedSlotType != null;

    if (isFullSlot) {
      payload['is_multiple_slot'] = 0;

      final String slotTypeRaw = state.selectedSlotType!.trim().toLowerCase();
      if (slotTypeRaw == 'full day' ||
          slotTypeRaw == 'fullday' ||
          slotTypeRaw == 'full_day') {
        payload['slot_type'] = 'full_day';
      } else if (slotTypeRaw == 'full week' ||
          slotTypeRaw == 'fullweek' ||
          slotTypeRaw == 'full_week') {
        payload['slot_type'] = 'full_week';
      } else if (slotTypeRaw == 'whole month' ||
          slotTypeRaw == 'wholemonth' ||
          slotTypeRaw == 'whole_month' ||
          slotTypeRaw == 'full month' ||
          slotTypeRaw == 'full_month') {
        payload['slot_type'] = 'full_month';
      } else {
        payload['slot_type'] = slotTypeRaw;
      }

      final dateRanges = <Map<String, String>>[];
      if (payload['slot_type'] == 'full_month') {
        final Map<String, List<DateTime>> groups = {};
        for (final date in state.selectedMonthlyDates) {
          final key = '${date.year}-${date.month}';
          groups.putIfAbsent(key, () => []).add(date);
        }
        final sortedKeys = groups.keys.toList()
          ..sort((a, b) {
            final partsA = a.split('-');
            final partsB = b.split('-');
            final yearA = int.parse(partsA[0]);
            final monthA = int.parse(partsA[1]);
            final yearB = int.parse(partsB[0]);
            final monthB = int.parse(partsB[1]);
            if (yearA != yearB) return yearA.compareTo(yearB);
            return monthA.compareTo(monthB);
          });
        for (final key in sortedKeys) {
          final parts = key.split('-');
          final year = int.parse(parts[0]);
          final month = int.parse(parts[1]);
          final start = DateTime(year, month, 1);
          final end = DateTime(year, month + 1, 0);
          dateRanges.add({
            'start_date': DateFormat('yyyy-MM-dd').format(start),
            'end_date': DateFormat('yyyy-MM-dd').format(end),
          });
        }
      } else if (payload['slot_type'] == 'full_week') {
        final Map<DateTime, List<DateTime>> groups = {};
        for (final date in state.selectedMonthlyDates) {
          final offset = date.weekday % 7;
          final sunday = DateTime(
            date.year,
            date.month,
            date.day,
          ).subtract(Duration(days: offset));
          groups.putIfAbsent(sunday, () => []).add(date);
        }
        final sortedSundays = groups.keys.toList()..sort();
        for (final sunday in sortedSundays) {
          final weekDates = groups[sunday]!..sort();
          dateRanges.add({
            'start_date': DateFormat('yyyy-MM-dd').format(weekDates.first),
            'end_date': DateFormat('yyyy-MM-dd').format(weekDates.last),
          });
        }
      } else {
        // full_day: end_date is ""
        final sortedDates = state.selectedMonthlyDates.toList()..sort();
        for (final date in sortedDates) {
          dateRanges.add({
            'start_date': DateFormat('yyyy-MM-dd').format(date),
            'end_date': '',
          });
        }
      }
      payload['date_ranges'] = dateRanges;

      final String requestDatesStr;
      if (state.selectedFullSlotsDates != null) {
        requestDatesStr = state.selectedFullSlotsDates!;
      } else {
        requestDatesStr = DateFormat('yyyy-MM-dd').format(state.selectedDate);
      }
      final requestWeeksStr = state.selectedFullSlotsWeekNo.toString();

      final String requestMonthsStr;
      if (state.isFullSlotsMonthSelectMode &&
          state.selectedMonthlyDates.isNotEmpty) {
        requestMonthsStr = state.selectedMonthlyDates
            .map((d) => DateFormat('yyyy-MM').format(d))
            .join(',');
      } else if (state.selectedFullSlotsMonth != null) {
        requestMonthsStr = state.selectedFullSlotsMonth!;
      } else {
        requestMonthsStr = DateFormat('yyyy-MM').format(state.selectedDate);
      }

      final providerParams = (
        sportId: widget.selectedSport.id,
        branchId: widget.club.id,
        dates: requestDatesStr,
        weeks: requestWeeksStr,
        months: requestMonthsStr,
      );

      final fullSlotsResponse = ref
          .read(fullSlotsDataProvider(providerParams))
          .value;
      final fullSlots = fullSlotsResponse?.fullSlots;

      final selectedSlotesList = <Map<String, dynamic>>[];
      for (final courtLabel in state.selectedFullSlotCourts) {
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
        if (courtModel != null) {
          final fullSlotsList = fullSlots ?? <CourtFullSlotsModel>[];
          final courtFullSlots = fullSlotsList.firstWhere(
            (c) =>
                c.courtId == courtModel!.id ||
                c.courtNo.toString() == courtModel.courtNo.toString(),
            orElse: () => CourtFullSlotsModel(),
          );
          final category = _getSelectedCategoryLocal(
            courtFullSlots,
            state.selectedSlotType,
          );
          final price = category?.price?.toInt() ?? 0;
          final discountPercent = category?.discount?.toDouble() ?? 0.0;

          final List<FullSlotItemModel> allInnerSlots = [];
          if (category != null) {
            allInnerSlots.addAll(_getInnerSlotsLocal(category));
          }

          // For full slots (full_day, full_week, full_month), the API expects a single entry per court.
          // The backend calculates the total slots internally based on the date_ranges.
          // Therefore, we do not need to split by available vs waiting slots here.
          selectedSlotesList.add({
            'court_id': courtModel.id ?? 0,
            'court_no': courtModel.courtNo,
            'is_privilege': 0,
            'per_slot_amt': price,
            'no_guest_inviting': _allowGuests ? _guestCount : 0,
            'isWaiting': false,
            'is_waiting': false,
          });
        }
      }
      payload['selected_slotes'] = selectedSlotesList;
      payload['_requestDatesStr'] = requestDatesStr;
      payload['_requestWeeksStr'] = requestWeeksStr;
      payload['_requestMonthsStr'] = requestMonthsStr;

      // Clean up any repeated-slot specific fields that shouldn't be here
      if (payload['slot_type'] == 'full_month') {
        final sortedDates = state.selectedMonthlyDates.toList()..sort();
        final firstDate = sortedDates.isNotEmpty
            ? sortedDates.first
            : state.selectedDate;
        final lastDate = sortedDates.isNotEmpty
            ? sortedDates.last
            : state.selectedDate;

        payload['start_date'] = DateFormat(
          'yyyy-MM-dd',
        ).format(DateTime(firstDate.year, firstDate.month, 1));
        payload['end_date'] = DateFormat(
          'yyyy-MM-dd',
        ).format(DateTime(lastDate.year, lastDate.month + 1, 0));
      } else {
        payload.remove('start_date');
        payload.remove('end_date');
      }
      payload.remove('start_time');
      payload.remove('end_time');
      payload.remove('days');
    } else {
      payload['is_multiple_slot'] = state.isMultipleSlot ? 1 : 0;

      // Map slot_type string just in case it wasn't already cleaned
      if (payload.containsKey('slot_type') && payload['slot_type'] != null) {
        final String frequency = payload['slot_type']
            .toString()
            .trim()
            .toLowerCase();
        if (frequency == 'every day' || frequency == 'everyday') {
          payload['slot_type'] = 'everyday';
        } else if (frequency == 'every week' || frequency == 'everyweek') {
          payload['slot_type'] = 'every week';
        } else if (frequency == 'every month' || frequency == 'everymonth') {
          payload['slot_type'] = 'every month';
        } else {
          payload['slot_type'] = frequency;
        }
      }

      if (!state.isMultipleSlot) {
        payload.remove('slot_type');
        payload.remove('days');
        payload.remove('start_date');
        payload.remove('end_date');
        payload.remove('start_time');
        payload.remove('end_time');

        // Build flat list of selected slots for single day slot booking
        final singleSlotList = <Map<String, dynamic>>[];
        final formattedDate = DateFormat(
          'yyyy-MM-dd',
        ).format(state.selectedDate);
        final Set<String> addedSlotKeys = <String>{};
        final List<String> bundleSlotTimesLog = <String>[];
        final List<String> singleSlotTimesLog = <String>[];

        // 1. Process selected general bundles
        for (final entry in state.selectedGeneralBundles.entries) {
          if (entry.value == true) {
            final parts = entry.key.split('_');
            if (parts.length >= 3) {
              final courtIdentifier = parts[0];
              final startSlotTime = parts[1];
              CourtModel court = widget.courts.firstWhere((c) {
                final cId =
                    (c.courtNo?.toString()) ?? c.courtName ?? c.id?.toString();
                return cId?.toLowerCase() == courtIdentifier.toLowerCase();
              }, orElse: () => CourtModel());
              if (court.id == null) {
                final cNo = int.tryParse(courtIdentifier);
                if (cNo != null && cNo >= 0 && cNo < widget.courts.length) {
                  court = widget.courts[cNo];
                }
              }
              if (court.id != null) {
                final slots = court.generalSlots ?? <BookingSlotModel>[];
                final sortedSlots = List<BookingSlotModel>.from(slots)
                  ..sort((a, b) => (a.slot ?? '').compareTo(b.slot ?? ''));
                final idx = sortedSlots.indexWhere(
                  (s) => s.slot == startSlotTime,
                );
                if (idx != -1) {
                  final slot = sortedSlots[idx];
                  final bool hasNext = idx + 1 < sortedSlots.length;
                  final nextSlot = hasNext ? sortedSlots[idx + 1] : slot;

                  final List<BookingSlotModel> selectedSlotsInBundle = [
                    slot,
                    if (hasNext) nextSlot,
                  ];

                  final List<BookingSlotModel> availableInBundle = [];
                  final List<BookingSlotModel> waitingInBundle = [];

                  for (final s in selectedSlotsInBundle) {
                    if (s.isNotAvailableSlot) {
                      continue;
                    }
                    final apiTime = _formatSlotTimeForApi(s.slot ?? '');
                    if (!addedSlotKeys.add('${court.id}_0_$apiTime')) {
                      debugPrint(
                        '🔁 [DEDUPLICATED GENERAL BUNDLE SLOT] Skipping overlapping slot $apiTime on court ${court.id}',
                      );
                      continue;
                    }
                    bundleSlotTimesLog.add('General|$apiTime');
                    if (s.isAvailableSlot) {
                      availableInBundle.add(s);
                    } else if (s.isWaitlistedSlot) {
                      waitingInBundle.add(s);
                    }
                  }

                  if (availableInBundle.isNotEmpty) {
                    final totalAmt = availableInBundle.fold<int>(
                      0,
                      (sum, s) => sum + (s.price?.toInt() ?? 0),
                    );
                    final totalDiscountAmt = availableInBundle.fold<double>(
                      0.0,
                      (sum, s) {
                        final discPct = SlotDiscountConfig.resolveBundleDiscount(
                          s.discount?.toDouble() ?? 0.0,
                        );
                        return sum +
                            ((s.price?.toDouble() ?? 0.0) * (discPct / 100.0));
                      },
                    );
                    final avgDiscountPercent =
                        availableInBundle.fold<double>(
                          0.0,
                          (sum, s) =>
                              sum +
                              SlotDiscountConfig.resolveBundleDiscount(
                                s.discount?.toDouble() ?? 0.0,
                              ),
                        ) /
                        availableInBundle.length;

                    singleSlotList.add({
                      'is_privilege': 0,
                      'court_id': court.id,
                      'court_no': court.courtNo,
                      'slot_date': formattedDate,
                      'slot_time': availableInBundle
                          .map(
                            (s) => {
                              'slot_time': _formatSlotTimeForApi(s.slot ?? ''),
                            },
                          )
                          .toList(),
                      'no_slots': availableInBundle.length,
                      'per_slot_amt':
                          availableInBundle.first.price?.toInt() ?? 0,
                      'total_amt': totalAmt,
                      'discount': avgDiscountPercent,
                      'discount_amt': totalDiscountAmt,
                      'no_guest_inviting': _allowGuests ? _guestCount : 0,
                      'isWaiting': false,
                      'is_waiting': false,
                    });
                  }

                  if (waitingInBundle.isNotEmpty) {
                    final totalAmt = waitingInBundle.fold<int>(
                      0,
                      (sum, s) => sum + (s.price?.toInt() ?? 0),
                    );
                    final totalDiscountAmt = waitingInBundle.fold<double>(
                      0.0,
                      (sum, s) {
                        final discPct = SlotDiscountConfig.resolveBundleDiscount(
                          s.discount?.toDouble() ?? 0.0,
                        );
                        return sum +
                            ((s.price?.toDouble() ?? 0.0) * (discPct / 100.0));
                      },
                    );
                    final avgDiscountPercent =
                        waitingInBundle.fold<double>(
                          0.0,
                          (sum, s) =>
                              sum +
                              SlotDiscountConfig.resolveBundleDiscount(
                                s.discount?.toDouble() ?? 0.0,
                              ),
                        ) /
                        waitingInBundle.length;

                    singleSlotList.add({
                      'is_privilege': 0,
                      'court_id': court.id,
                      'court_no': court.courtNo,
                      'slot_date': formattedDate,
                      'slot_time': waitingInBundle
                          .map(
                            (s) => {
                              'slot_time': _formatSlotTimeForApi(s.slot ?? ''),
                            },
                          )
                          .toList(),
                      'no_slots': waitingInBundle.length,
                      'per_slot_amt': waitingInBundle.first.price?.toInt() ?? 0,
                      'total_amt': totalAmt,
                      'discount': avgDiscountPercent,
                      'discount_amt': totalDiscountAmt,
                      'no_guest_inviting': _allowGuests ? _guestCount : 0,
                      'isWaiting': true,
                      'is_waiting': true,
                    });
                  }
                }
              }
            }
          }
        }

        // 2. Process selected privilege bundles
        for (final entry in state.selectedPrivilegeBundles.entries) {
          if (entry.value == true) {
            final parts = entry.key.split('_');
            if (parts.length >= 3) {
              final courtIdentifier = parts[0];
              final startSlotTime = parts[1];
              CourtModel court = widget.courts.firstWhere((c) {
                final cId =
                    (c.courtNo?.toString()) ?? c.courtName ?? c.id?.toString();
                return cId?.toLowerCase() == courtIdentifier.toLowerCase();
              }, orElse: () => CourtModel());
              if (court.id == null) {
                final cNo = int.tryParse(courtIdentifier);
                if (cNo != null && cNo >= 0 && cNo < widget.courts.length) {
                  court = widget.courts[cNo];
                }
              }
              if (court.id != null) {
                final slots = court.privilegeSlots ?? <BookingSlotModel>[];
                final sortedSlots = List<BookingSlotModel>.from(slots)
                  ..sort((a, b) => (a.slot ?? '').compareTo(b.slot ?? ''));
                final idx = sortedSlots.indexWhere(
                  (s) => s.slot == startSlotTime,
                );
                if (idx != -1) {
                  final slot = sortedSlots[idx];
                  final bool hasNext = idx + 1 < sortedSlots.length;
                  final nextSlot = hasNext ? sortedSlots[idx + 1] : slot;

                  final List<BookingSlotModel> selectedSlotsInBundle = [
                    slot,
                    if (hasNext) nextSlot,
                  ];

                  final List<BookingSlotModel> availableInBundle = [];
                  final List<BookingSlotModel> waitingInBundle = [];

                  for (final s in selectedSlotsInBundle) {
                    if (s.isNotAvailableSlot) {
                      continue;
                    }
                    final apiTime = _formatSlotTimeForApi(s.slot ?? '');
                    if (!addedSlotKeys.add('${court.id}_1_$apiTime')) {
                      debugPrint(
                        '🔁 [DEDUPLICATED PRIVILEGE BUNDLE SLOT] Skipping overlapping slot $apiTime on court ${court.id}',
                      );
                      continue;
                    }
                    bundleSlotTimesLog.add('Privilege|$apiTime');
                    if (s.isAvailableSlot) {
                      availableInBundle.add(s);
                    } else if (s.isWaitlistedSlot) {
                      waitingInBundle.add(s);
                    }
                  }

                  if (availableInBundle.isNotEmpty) {
                    final totalAmt = availableInBundle.fold<int>(
                      0,
                      (sum, s) => sum + (s.price?.toInt() ?? 0),
                    );
                    final totalDiscountAmt = availableInBundle.fold<double>(
                      0.0,
                      (sum, s) {
                        final discPct = SlotDiscountConfig.resolveBundleDiscount(
                          s.discount?.toDouble() ?? 0.0,
                        );
                        return sum +
                            ((s.price?.toDouble() ?? 0.0) * (discPct / 100.0));
                      },
                    );
                    final avgDiscountPercent =
                        availableInBundle.fold<double>(
                          0.0,
                          (sum, s) =>
                              sum +
                              SlotDiscountConfig.resolveBundleDiscount(
                                s.discount?.toDouble() ?? 0.0,
                              ),
                        ) /
                        availableInBundle.length;

                    singleSlotList.add({
                      'is_privilege': 1,
                      'court_id': court.id,
                      'court_no': court.courtNo,
                      'slot_date': formattedDate,
                      'slot_time': availableInBundle
                          .map(
                            (s) => {
                              'slot_time': _formatSlotTimeForApi(s.slot ?? ''),
                            },
                          )
                          .toList(),
                      'no_slots': availableInBundle.length,
                      'per_slot_amt':
                          availableInBundle.first.price?.toInt() ?? 0,
                      'total_amt': totalAmt,
                      'discount': avgDiscountPercent,
                      'discount_amt': totalDiscountAmt,
                      'no_guest_inviting': _allowGuests ? _guestCount : 0,
                      'isWaiting': false,
                      'is_waiting': false,
                    });
                  }

                  if (waitingInBundle.isNotEmpty) {
                    final totalAmt = waitingInBundle.fold<int>(
                      0,
                      (sum, s) => sum + (s.price?.toInt() ?? 0),
                    );
                    final totalDiscountAmt = waitingInBundle.fold<double>(
                      0.0,
                      (sum, s) {
                        final discPct = SlotDiscountConfig.resolveBundleDiscount(
                          s.discount?.toDouble() ?? 0.0,
                        );
                        return sum +
                            ((s.price?.toDouble() ?? 0.0) * (discPct / 100.0));
                      },
                    );
                    final avgDiscountPercent =
                        waitingInBundle.fold<double>(
                          0.0,
                          (sum, s) =>
                              sum +
                              SlotDiscountConfig.resolveBundleDiscount(
                                s.discount?.toDouble() ?? 0.0,
                              ),
                        ) /
                        waitingInBundle.length;

                    singleSlotList.add({
                      'is_privilege': 1,
                      'court_id': court.id,
                      'court_no': court.courtNo,
                      'slot_date': formattedDate,
                      'slot_time': waitingInBundle
                          .map(
                            (s) => {
                              'slot_time': _formatSlotTimeForApi(s.slot ?? ''),
                            },
                          )
                          .toList(),
                      'no_slots': waitingInBundle.length,
                      'per_slot_amt': waitingInBundle.first.price?.toInt() ?? 0,
                      'total_amt': totalAmt,
                      'discount': avgDiscountPercent,
                      'discount_amt': totalDiscountAmt,
                      'no_guest_inviting': _allowGuests ? _guestCount : 0,
                      'isWaiting': true,
                      'is_waiting': true,
                    });
                  }
                }
              }
            }
          }
        }

        // 3. Process individual general slot selections (just in case)
        for (final entry in state.selectedGeneralSlots.entries) {
          if (entry.value == true) {
            final parts = entry.key.split('_');
            if (parts.length == 2) {
              final courtIdentifier = parts[0];
              final slotTime = parts[1];
              CourtModel court = widget.courts.firstWhere((c) {
                final cId =
                    (c.courtNo?.toString()) ?? c.courtName ?? c.id?.toString();
                return cId?.toLowerCase() == courtIdentifier.toLowerCase();
              }, orElse: () => CourtModel());
              if (court.id == null) {
                final cNo = int.tryParse(courtIdentifier);
                if (cNo != null && cNo >= 0 && cNo < widget.courts.length) {
                  court = widget.courts[cNo];
                }
              }
              if (court.id != null) {
                final apiTime = _formatSlotTimeForApi(slotTime);
                if (!addedSlotKeys.add('${court.id}_0_$apiTime')) {
                  debugPrint(
                    '🔁 [DEDUPLICATED GENERAL SINGLE SLOT] Skipping $apiTime on court ${court.id} (already covered by bundle)',
                  );
                  continue;
                }
                singleSlotTimesLog.add('General|$apiTime');
                final slots = court.generalSlots ?? <BookingSlotModel>[];
                final slot = slots.firstWhere(
                  (s) => s.slot == slotTime,
                  orElse: () => BookingSlotModel(),
                );
                if (slot.isNotAvailableSlot) continue;
                final discountPercent =
                    SlotDiscountConfig.resolveSingleSlotDiscount(
                      slot.discount?.toDouble() ?? 0.0,
                    );
                final price = slot.price?.toDouble() ?? 0.0;
                final discountAmt = price * (discountPercent / 100.0);

                final isWaiting = slot.isWaitlistedSlot;

                singleSlotList.add({
                  'is_privilege': 0,
                  'court_id': court.id,
                  'court_no': court.courtNo,
                  'slot_date': formattedDate,
                  'slot_time': [
                    {'slot_time': apiTime},
                  ],
                  'no_slots': 1,
                  'per_slot_amt': slot.price?.toInt() ?? 0,
                  'total_amt': slot.price?.toInt() ?? 0,
                  'discount': discountPercent,
                  'discount_amt': discountAmt,
                  'no_guest_inviting': _allowGuests ? _guestCount : 0,
                  'isWaiting': isWaiting,
                  'is_waiting': isWaiting,
                });
              }
            }
          }
        }

        // 4. Process individual privilege slot selections (just in case)
        for (final entry in state.selectedPrivilegeSlots.entries) {
          if (entry.value == true) {
            final parts = entry.key.split('_');
            if (parts.length == 2) {
              final courtIdentifier = parts[0];
              final slotTime = parts[1];
              CourtModel court = widget.courts.firstWhere((c) {
                final cId =
                    (c.courtNo?.toString()) ?? c.courtName ?? c.id?.toString();
                return cId?.toLowerCase() == courtIdentifier.toLowerCase();
              }, orElse: () => CourtModel());
              if (court.id == null) {
                final cNo = int.tryParse(courtIdentifier);
                if (cNo != null && cNo >= 0 && cNo < widget.courts.length) {
                  court = widget.courts[cNo];
                }
              }
              if (court.id != null) {
                final apiTime = _formatSlotTimeForApi(slotTime);
                if (!addedSlotKeys.add('${court.id}_1_$apiTime')) {
                  debugPrint(
                    '🔁 [DEDUPLICATED PRIVILEGE SINGLE SLOT] Skipping $apiTime on court ${court.id} (already covered by bundle)',
                  );
                  continue;
                }
                singleSlotTimesLog.add('Privilege|$apiTime');
                final slots = court.privilegeSlots ?? <BookingSlotModel>[];
                final slot = slots.firstWhere(
                  (s) => s.slot == slotTime,
                  orElse: () => BookingSlotModel(),
                );
                if (slot.isNotAvailableSlot) continue;
                final discountPercent =
                    SlotDiscountConfig.resolveSingleSlotDiscount(
                      slot.discount?.toDouble() ?? 0.0,
                    );
                final price = slot.price?.toDouble() ?? 0.0;
                final discountAmt = price * (discountPercent / 100.0);

                final isWaiting = slot.isWaitlistedSlot;

                singleSlotList.add({
                  'is_privilege': 1,
                  'court_id': court.id,
                  'court_no': court.courtNo,
                  'slot_date': formattedDate,
                  'slot_time': [
                    {'slot_time': apiTime},
                  ],
                  'no_slots': 1,
                  'per_slot_amt': slot.price?.toInt() ?? 0,
                  'total_amt': slot.price?.toInt() ?? 0,
                  'discount': discountPercent,
                  'discount_amt': discountAmt,
                  'no_guest_inviting': _allowGuests ? _guestCount : 0,
                  'isWaiting': isWaiting,
                  'is_waiting': isWaiting,
                });
              }
            }
          }
        }

        bundleSlotTimesLog.sort();
        singleSlotTimesLog.sort();
        debugPrint('==================================================');
        debugPrint('🧾 [SelectedBundleReviewScreen] SLOT SOURCE BREAKDOWN');
        debugPrint('📦 Bundle Bar (1-Hour) Slots: $bundleSlotTimesLog');
        debugPrint('🎯 Single (30-Min) Slots: $singleSlotTimesLog');
        debugPrint('==================================================');

        payload['selected_slotes'] = singleSlotList;
      } else {
        final String frequency = state.selectedFrequency.trim().toLowerCase();
        if (frequency == 'every day' || frequency == 'everyday') {
          payload['slot_type'] = 'everyday';
        } else if (frequency == 'every week' || frequency == 'everyweek') {
          payload['slot_type'] = 'every week';
        } else if (frequency == 'every month' || frequency == 'everymonth') {
          payload['slot_type'] = 'every month';
        } else {
          payload['slot_type'] = frequency.isNotEmpty ? frequency : 'everyday';
        }

        if (payload['slot_type'] == 'every month') {
          if (state.isFixedDates) {
            payload['month_type'] = 'fixed_dates';
            payload['fixed_dates'] = state.selectedMonthlyDates
                .map((date) => DateFormat('yyyy-MM-dd').format(date))
                .toList();
          } else if (state.isFixedDaysOfWeeks) {
            payload['month_type'] = 'fixed_days_of_weeks';
            final weekDaysNames = [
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
                  daysInWeek.add(weekDaysNames[dayIdx]);
                }
              }
              if (daysInWeek.isNotEmpty) {
                fixedWeeks[(weekIdx + 1).toString()] = daysInWeek;
              }
            }
            payload['fixed_weeks'] = fixedWeeks;
          }
        }

        final weekDays = [
          'Sunday',
          'Monday',
          'Tuesday',
          'Wednesday',
          'Thursday',
          'Friday',
          'Saturday',
        ];

        List<String> getPayloadDays() {
          if (state.repeatType == RepeatType.daily) {
            return weekDays.map((day) => day.toLowerCase()).toList();
          }

          if (state.repeatType == RepeatType.weekly) {
            final List<String> days = [];
            for (int i = 0; i < state.selectedDays.length; i++) {
              if (state.selectedDays[i]) {
                days.add(weekDays[i]);
              }
            }
            return days.map((day) => day.toLowerCase()).toList();
          }

          if (state.isFixedDaysOfWeeks) {
            final selectedDayNames = <String>{};
            for (var week in state.monthlyWeekDaysList) {
              for (int i = 0; i < week.length; i++) {
                if (week[i]) selectedDayNames.add(weekDays[i]);
              }
            }
            return selectedDayNames.map((day) => day.toLowerCase()).toList();
          }

          final selectedDayNames = <String>{};
          for (var date in state.selectedMonthlyDates) {
            selectedDayNames.add(weekDays[date.weekday % 7]);
          }
          return selectedDayNames.map((day) => day.toLowerCase()).toList();
        }

        payload['days'] = getPayloadDays();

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
          payload['start_date'] = DateFormat(
            'yyyy-MM',
          ).format(resolvedStartDate);
          payload['end_date'] = DateFormat('yyyy-MM').format(resolvedEndDate);
        } else {
          payload['start_date'] = DateFormat(
            'yyyy-MM-dd',
          ).format(resolvedStartDate);
          payload['end_date'] = DateFormat(
            'yyyy-MM-dd',
          ).format(resolvedEndDate);
        }

        final resolvedStartTime =
            state.startTime ?? const TimeOfDay(hour: 8, minute: 0);
        final resolvedEndTime =
            state.endTime ?? const TimeOfDay(hour: 10, minute: 30);
        String formatTime(TimeOfDay time) {
          return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
        }

        payload['start_time'] = '${formatTime(resolvedStartTime)}:00';
        payload['end_time'] = '${formatTime(resolvedEndTime)}:00';

        final selectedSlots = _extractSelectedSlots(state);

        payload['selected_slotes'] = {
          'available': selectedSlots['available'] ?? <Map<String, dynamic>>[],
          'waiting': selectedSlots['waiting'] ?? <Map<String, dynamic>>[],
        };
      }

      payload.remove('date_ranges');
    }

    return payload;
  }

  FullSlotsCategoryModel? _getSelectedCategoryLocal(
    CourtFullSlotsModel? courtData,
    String? selectedSlotType,
  ) {
    if (selectedSlotType == null) return null;
    final typeLower = selectedSlotType.trim().toLowerCase();

    if (typeLower == 'full day' ||
        typeLower == 'fullday' ||
        typeLower == 'full_day' ||
        typeLower == AppStrings.fullDay.toLowerCase()) {
      return _aggregateCategoryLocal(courtData?.fullDay);
    }
    if (typeLower == 'full week' ||
        typeLower == 'fullweek' ||
        typeLower == 'full_week' ||
        typeLower == AppStrings.fullWeek.toLowerCase()) {
      return _aggregateCategoryLocal(courtData?.fullWeek);
    }
    if (typeLower == 'whole month' ||
        typeLower == 'wholemonth' ||
        typeLower == 'whole_month' ||
        typeLower == AppStrings.wholeMonth.toLowerCase()) {
      return _aggregateCategoryLocal(courtData?.fullMonth);
    }
    return null;
  }

  FullSlotsCategoryModel? _aggregateCategoryLocal(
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

  List<FullSlotItemModel> _flattenSlotGroupsLocal(
    List<FullSlotsCategoryModel>? groups,
  ) {
    final result = <FullSlotItemModel>[];
    for (final group in groups ?? const <FullSlotsCategoryModel>[]) {
      if (group.slots != null) {
        result.addAll(group.slots!);
      }
      result.addAll(_flattenSlotGroupsLocal(group.days));
    }
    return result;
  }

  List<FullSlotItemModel> _getInnerSlotsLocal(
    FullSlotsCategoryModel? category,
  ) {
    if (category == null) return <FullSlotItemModel>[];
    final result = <FullSlotItemModel>[];
    if (category.slots != null) {
      result.addAll(category.slots!);
    }
    result.addAll(_flattenSlotGroupsLocal(category.days));
    return result;
  }

  Map<String, List<Map<String, dynamic>>> _extractSelectedSlots(
    SelectedClubBookingState state,
  ) {
    final slotsResponse = state.slotsResponse;
    if (slotsResponse == null) {
      return {
        'available': <Map<String, dynamic>>[],
        'waiting': <Map<String, dynamic>>[],
      };
    }

    final available = <Map<String, dynamic>>[];
    final waiting = <Map<String, dynamic>>[];

    void collect(SlotGroupResponseModel? group, String category) {
      for (final entry in [
        ('available', group?.available ?? <SlotGroupModel>[]),
        ('waiting', group?.waiting ?? <SlotGroupModel>[]),
      ]) {
        final status = entry.$1;
        final groups = entry.$2;

        for (final slotGroup in groups) {
          for (final slot in slotGroup.slots ?? <SlotAmountApiModel>[]) {
            final courtId = slot.courtId;
            if (courtId == null) continue;

            final key =
                '${category}_${status}_${courtId}_${slot.perSlotAmt ?? 0}';
            if (!state.selectedSummarySlots.contains(key)) continue;

            final court = widget.courts.firstWhere(
              (c) => c.id == courtId,
              orElse: () => CourtModel(),
            );

            double totalDiscountAmt = 0.0;
            double avgDiscountPercent = 0.0;
            int selectedCount = 0;

            final slotsList = category == 'privilege'
                ? (court.privilegeSlots ?? <BookingSlotModel>[])
                : (court.generalSlots ?? <BookingSlotModel>[]);

            for (final s in slotsList) {
              final slotKey = '${court.courtNo}_${s.slot}';
              final isSelected = category == 'privilege'
                  ? state.selectedPrivilegeSlots[slotKey] == true
                  : state.selectedGeneralSlots[slotKey] == true;

              if (isSelected) {
                final price = s.price?.toDouble() ?? 0.0;
                final discount = s.discount?.toDouble() ?? 0.0;
                totalDiscountAmt += price * (discount / 100.0);
                avgDiscountPercent += discount;
                selectedCount++;
              }
            }

            final bundleMap = category == 'privilege'
                ? state.selectedPrivilegeBundles
                : state.selectedGeneralBundles;
            for (final entry in bundleMap.entries) {
              if (entry.value != true) continue;
              final parts = entry.key.split('_');
              if (parts.length >= 3) {
                final cNo = int.tryParse(parts[0]);
                final startSlotTime = parts[1];
                if (cNo == court.courtNo) {
                  final sortedSlots = List<BookingSlotModel>.from(slotsList)
                    ..sort((a, b) => (a.slot ?? '').compareTo(b.slot ?? ''));
                  final idx = sortedSlots.indexWhere(
                    (s) => s.slot == startSlotTime,
                  );
                  if (idx != -1) {
                    final s1 = sortedSlots[idx];
                    final s2 = (idx + 1 < sortedSlots.length)
                        ? sortedSlots[idx + 1]
                        : s1;

                    final price1 = s1.price?.toDouble() ?? 0.0;
                    final discount1 = s1.discount?.toDouble() ?? 0.0;
                    totalDiscountAmt += price1 * (discount1 / 100.0);

                    final price2 = s2.price?.toDouble() ?? 0.0;
                    final discount2 = s2.discount?.toDouble() ?? 0.0;
                    totalDiscountAmt += price2 * (discount2 / 100.0);

                    avgDiscountPercent += (discount1 + discount2);
                    selectedCount += 2;
                  }
                }
              }
            }

            if (selectedCount > 0) {
              avgDiscountPercent = avgDiscountPercent / selectedCount;
            }

            final slotPayload = <String, dynamic>{
              'court_id': courtId,
              'court_no': court.courtNo,
              'is_privilege': category == 'privilege' ? 1 : 0,
              'no_slots': slot.noSlots ?? 0,
              'per_slot_amt': slot.perSlotAmt?.toInt() ?? 0,
              'total_amt': slot.totalAmt?.toInt() ?? 0,
              'discount': avgDiscountPercent,
              'discount_amt': totalDiscountAmt,
              'no_guest_inviting': _allowGuests ? _guestCount : 0,
              'isWaiting': status == 'waiting',
              'is_waiting': status == 'waiting',
            };

            if (status == 'available') {
              available.add(slotPayload);
            } else {
              waiting.add(slotPayload);
            }
          }
        }
      }
    }

    collect(slotsResponse.general, 'general');
    collect(slotsResponse.privilege, 'privilege');

    return {'available': available, 'waiting': waiting};
  }

  bool _isFullSlotsEmpty(dynamic fullSlots) {
    if (fullSlots == null) return true;

    if (fullSlots is Map) {
      return fullSlots.isEmpty;
    }

    if (fullSlots is List) {
      return fullSlots.isEmpty;
    }

    return false;
  }

  Widget _buildReviewSelectionShimmer(double availableHeight) {
    final targetHeight = (availableHeight - 40.h).clamp(220.0, double.infinity);

    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: SizedBox(
        height: targetHeight,
        child: Container(
          padding: EdgeInsets.all(18.r),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: Colors.grey.shade300, width: 1.w),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 22.h,
                width: 150.w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6.r),
                ),
              ),
              SizedBox(height: 24.h),
              Expanded(
                child: ListView(
                  physics: const NeverScrollableScrollPhysics(),
                  children: List.generate(2, (index) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: index == 1 ? 0 : 20.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              height: 14.h,
                              width: 190.w,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Container(
                            height: 14.h,
                            width: 120.w,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6.r),
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Row(
                            children: [
                              Container(
                                height: 50.h,
                                width: 100.w,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              SizedBox(width: 16.w),
                              Container(
                                height: 35.h,
                                width: 100.w,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFullSlotsErrorBox() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 24.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: Colors.red.shade100, width: 1.w),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48.w,
            height: 48.w,
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.error_outline_rounded,
              color: Colors.red.shade400,
              size: 26.sp,
            ),
          ),
          SizedBox(height: 14.h),
          Text(
            'Something went wrong while selecting the slots type',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
              height: 1.4,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            'Please go back and try selecting the slots again.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 12.sp,
              fontWeight: FontWeight.w400,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

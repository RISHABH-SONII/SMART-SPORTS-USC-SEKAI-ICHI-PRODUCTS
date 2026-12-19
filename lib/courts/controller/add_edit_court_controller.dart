import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../courts/models/check_court_booking_request.dart';
import '../../../../../courts/models/check_court_booking_response.dart';
import '../../../../../courts/models/court_image_upload_item.dart';
import '../../../../../courts/providers/club_court_repository_provider.dart';
import '../../../../../courts/providers/court_booking_check_provider.dart';
import '../../../../../courts/providers/court_save_provider.dart';
import '../add_court_schedule/controller/add_court_schedule_controller.dart';
import '../add_court_schedule/models/court_schedule_ui_model.dart';
import '../models/court_booking_response.dart';

// ==========================================================
// STATE
// ==========================================================

class AddEditCourtState {
  final bool isLoading;
  final String? errorMessage;

  const AddEditCourtState({this.isLoading = false, this.errorMessage});

  AddEditCourtState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return AddEditCourtState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearErrorMessage
          ? null
          : errorMessage ?? this.errorMessage,
    );
  }
}

// ==========================================================
// CONTROLLER
// ==========================================================

class AddEditCourtController extends Notifier<AddEditCourtState> {
  @override
  AddEditCourtState build() {
    return const AddEditCourtState();
  }

  // ==========================================================
  // FINAL SAVE API
  // ==========================================================

  Future<CourtBookingResponse> save({
    required int branchId,
    required int sportId,
  }) async {
    final scheduleState = ref.read(addCourtScheduleControllerProvider);

    final validationError = _validateBeforeSave(
      scheduleState.courts,
      scheduleState.billing,
    );
    if (validationError != null) {
      throw Exception(validationError);
    }

    state = state.copyWith(isLoading: true, clearErrorMessage: true);

    try {
      final body = _buildCourtStorePayload(
        branchId: branchId,
        sportId: sportId,
        courts: scheduleState.courts,
        coaches: scheduleState.coaches,
        billing: scheduleState.billing,
        offers: scheduleState.offers,
      );

      final saveResponse = await ref
          .read(courtSaveProvider.notifier)
          .save(body);

      state = state.copyWith(isLoading: false, clearErrorMessage: true);

      return saveResponse;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  // ==========================================================
  // UPLOAD IMAGES AFTER SAVE
  // Matches each court's picked image to a courtId.
  // For new courts (no courtId before save), resolve from save response.
  // ==========================================================

  /// Returns true if at least one image was uploaded.
  Future<bool> uploadPendingImages({
    required List<CourtModel> courts,
    required List<CourtSchedule> savedCourts,
  }) async {
    final uploads = <CourtImageUploadItem>[];

    for (final court in courts) {
      final imageFile = court.newImageFile;
      if (imageFile == null) continue;

      int? courtId = court.courtId;

      if (courtId == null) {
        final courtNo = int.tryParse(court.courtNumber) ?? 0;
        for (final saved in savedCourts) {
          if (saved.courtNo == courtNo) {
            courtId = saved.id;
            break;
          }
        }
      }

      if (courtId != null) {
        uploads.add(
          CourtImageUploadItem(courtId: courtId, imageFile: imageFile),
        );
      }
    }

    if (uploads.isEmpty) return false;

    final repository = ref.read(clubCourtRepositoryProvider);
    await repository.uploadCourtImages(schedules: uploads);
    return true;
  }

  // ==========================================================
  // CHECK COURT BOOKING BEFORE SAVE
  // ==========================================================

  Future<List<CheckCourtBookingData>> checkCourtBookingBeforeSave({
    required int branchId,
    required int sportId,
    required List<CourtModel> changedCourts,
  }) async {
    if (changedCourts.isEmpty) return [];

    final request = buildCheckCourtBookingRequest(
      branchId: branchId,
      sportId: sportId,
      changedCourts: changedCourts,
    );

    final response = await ref
        .read(courtBookingCheckProvider.notifier)
        .checkBooking(request);

    return response.data;
  }

  CheckCourtBookingRequest buildCheckCourtBookingRequest({
    required int branchId,
    required int sportId,
    required List<CourtModel> changedCourts,
  }) {
    return CheckCourtBookingRequest(
      branchId: branchId,
      sportId: sportId,
      schedules: changedCourts.where((court) => court.courtId != null).expand((
        court,
      ) {
        final courtId = court.courtId!;
        final courtNo = int.tryParse(court.courtNumber) ?? 0;

        return court.schedules.where((schedule) => !schedule.isDeleted).map((
          schedule,
        ) {
          return CheckCourtSchedule(
            courtId: courtId,
            courtNo: courtNo,
            slotStartDate: _formatDateForApi(schedule.startDate),
            slots: schedule.days.map((day) {
              final hasPrivilege = day.isPrivilegeSlot ||
                  (day.preStartTime.trim().isNotEmpty &&
                      day.preEndTime.trim().isNotEmpty);

              return CheckCourtSlot(
                scheduleDay: day.day,
                startTime: _formatTimeForApi(day.startTime),
                endTime: _formatTimeForApi(day.endTime),
                isPrivilegeSlot: hasPrivilege ? 1 : 0,
                preStartTime: hasPrivilege
                    ? _formatTimeForApi(day.preStartTime)
                    : null,
                preEndTime: hasPrivilege
                    ? _formatTimeForApi(day.preEndTime)
                    : null,
              );
            }).toList(),
          );
        });
      }).toList(),
    );
  }

  // ==========================================================
  // VALIDATION — returns error message or null if valid
  // ==========================================================

  String? _validateBeforeSave(
    List<CourtModel> courts,
    Map<String, dynamic> billing,
  ) {
    if (courts.isEmpty) {
      return 'Please add at least one court with valid schedule';
    }

    // 1. Prevent duplicate court names/numbers
    final activeCourts = courts.where((c) => !c.isDeleted).toList();
    final names = activeCourts
        .map((c) => c.courtNumber.trim().toLowerCase())
        .toList();
    final uniqueNames = names.toSet();
    if (names.length != uniqueNames.length) {
      return 'Duplicate court names/numbers are not allowed';
    }

    for (final court in activeCourts) {
      if (court.courtNumber.trim().isEmpty) {
        return 'Please add at least one court with valid schedule';
      }
      if (court.type.trim().isEmpty) {
        return 'Please add at least one court with valid schedule';
      }
      if (court.status.trim().isEmpty) {
        return 'Please add at least one court with valid schedule';
      }

      for (final schedule in court.schedules.where((s) => !s.isDeleted)) {
        if (schedule.startDate.trim().isEmpty) {
          return 'Please add at least one court with valid schedule';
        }

        // Each schedule must have at least 1 slot
        if (schedule.days.isEmpty) {
          return 'Please add at least one court with valid schedule';
        }

        for (final day in schedule.days) {
          if (day.day.trim().isEmpty) {
            return 'Please add at least one court with valid schedule';
          }
          if (day.startTime.trim().isEmpty) {
            return 'Please add at least one court with valid schedule';
          }
          if (day.endTime.trim().isEmpty) {
            return 'Please add at least one court with valid schedule';
          }

          if (day.isPrivilegeSlot) {
            if (day.preStartTime.trim().isEmpty) {
              return 'Please add at least one court with valid schedule';
            }
            if (day.preEndTime.trim().isEmpty) {
              return 'Please add at least one court with valid schedule';
            }
          }
        }
      }
    }

    // 2. Ensure valid capacity if guest seating is enabled
    final guestSeating = billing['guest_seating'];
    final isSeatingEnabled =
        guestSeating == 1 || guestSeating == '1' || guestSeating == true;
    if (isSeatingEnabled) {
      final capacityVal = int.tryParse(billing['capacity']?.toString() ?? '');
      if (capacityVal == null || capacityVal <= 0) {
        return 'Please enter a valid seating capacity (minimum 1)';
      }
    }

    return null;
  }

  // ==========================================================
  // FINAL STORE / UPDATE PAYLOAD
  // ==========================================================

  Map<String, dynamic> _buildCourtStorePayload({
    required int branchId,
    required int sportId,
    required List<CourtModel> courts,
    required List<Map<String, dynamic>> coaches,
    required Map<String, dynamic> billing,
    required List<Map<String, dynamic>> offers,
  }) {
    return {
      'branch_id': branchId,
      'sport_id': sportId,
      'schedules': courts.where((court) => !court.isDeleted).map((court) {
        return {
          if (court.courtId != null) 'court_id': court.courtId,

          'court_no': int.tryParse(court.courtNumber) ?? 0,
          'sports_type': _formatCourtTypeForApi(court.type),
          'discount': int.tryParse(court.discount) ?? 0,

          'is_schedule_same': court.isScheduleSame ? 1 : 0,
          'court_name': court.isScheduleSame ? court.sameAsCourtNo : '',

          'is_break_after_each_booking': court.breakAfterBooking,
          'break_after_each_booking': int.tryParse(court.breakMinutes) ?? 0,

          'is_player_limit': court.isPlayerLimit,
          'max_players': int.tryParse(court.maxPlayers) ?? 0,

          'is_team_limit': court.isTeamLimit,
          'max_teams': int.tryParse(court.maxTeams) ?? 0,

          'status': _formatStatusForApi(court.status),

          'is_repeat_schedule_for_other_courts':
              court.repeatScheduleForOtherCourts ? 1 : 0,

          'slot_details': court.schedules
              .where((schedule) => !schedule.isDeleted)
              .map((schedule) {
                return {
                  'slot_start_date': _formatDateForApi(schedule.startDate),
                  'slot_end_date': _formatDateForApi(schedule.endDate),
                  'slots': schedule.days.map((day) {
                    final hasPrivilege = day.isPrivilegeSlot ||
                        (day.preStartTime.trim().isNotEmpty &&
                            day.preEndTime.trim().isNotEmpty);

                    return {
                      if (day.slotId != null) 'id': day.slotId,
                      'schedule_day': day.day,
                      'start_time': _formatTimeForApi(day.startTime),
                      'end_time': _formatTimeForApi(day.endTime),
                      'is_privilege_slot': hasPrivilege ? 1 : 0,
                      if (hasPrivilege)
                        'pre_start_time': _formatTimeForApi(day.preStartTime),
                      if (hasPrivilege)
                        'pre_end_time': _formatTimeForApi(day.preEndTime),
                    };
                  }).toList(),
                };
              })
              .toList(),

          if (court.scheduleType.trim().isNotEmpty)
            'schedule_type': court.scheduleType,
          if (court.fromDateTime.trim().isNotEmpty)
            'from_datetime': _formatDateTimeForApi(court.fromDateTime),
          if (court.toDateTime.trim().isNotEmpty)
            'to_datetime': _formatDateTimeForApi(court.toDateTime),
          if (court.note.trim().isNotEmpty) 'note': court.note,
        };
      }).toList(),

      'coaches': coaches.map((coach) {
        return {
          'coach_id': coach['coach_id'],
          'is_block': coach['is_block'] ?? false,
          'note': coach['note'] ?? '',
        };
      }).toList(),

      'billing': {
        'billing_meter': ((billing['billing_meter'] ?? []) as List).map((item) {
          return {
            'billing_meter': item['billing_meter'],
            'charges': int.tryParse(item['charges'].toString()) ?? 0,
          };
        }).toList(),
        'guest_seating': int.tryParse(billing['guest_seating'].toString()) ?? 0,
        'capacity': math.max(
          1,
          int.tryParse(billing['capacity'].toString()) ?? 1,
        ),
      },

      'my_offer': offers.map((offer) {
        return {
          'type': offer['type'] ?? '',
          'applicable_to_role': offer['applicable_to_role'] ?? [],
          'inclusions': offer['inclusions'] ?? '',
          'currency': offer['currency'] ?? 'USD',
          'per_booking_amt':
              int.tryParse(offer['per_booking_amt'].toString()) ?? 0,
          'per_day_amt': int.tryParse(offer['per_day_amt'].toString()) ?? 0,
          'per_week_amt': int.tryParse(offer['per_week_amt'].toString()) ?? 0,
          'per_month_amt': int.tryParse(offer['per_month_amt'].toString()) ?? 0,
          'per_year_amt': int.tryParse(offer['per_year_amt'].toString()) ?? 0,
        };
      }).toList(),
    };
  }

  // ==========================================================
  // FORMATTERS
  // ==========================================================

  String _formatTimeForApi(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';

    final parts = trimmed.split(':');

    if (parts.length >= 2) {
      return '${parts[0].trim().padLeft(2, '0')}:${parts[1].trim().padLeft(2, '0')}';
    }

    return trimmed;
  }

  String _formatCourtTypeForApi(String value) {
    switch (value.toLowerCase()) {
      case 'indoor':
        return 'indoor';
      case 'outdoor':
        return 'outdoor';
      default:
        return value.toLowerCase();
    }
  }

  String _formatStatusForApi(String value) {
    switch (value.toLowerCase()) {
      case 'available':
        return 'available';
      case 'maintenance':
        return 'maintenance';
      case 'unavailable':
        return 'unavailable';
      default:
        return value.toLowerCase();
    }
  }

  String _formatDateForApi(String dateStr) {
    if (dateStr.trim().isEmpty) return dateStr;

    // Already YYYY-MM-DD
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateStr)) {
      return dateStr;
    }

    try {
      // E.g. "Wednesday September 02, 2026"
      final format = DateFormat("EEEE MMMM dd, yyyy");
      final parsed = format.parse(dateStr);
      return DateFormat('yyyy-MM-dd').format(parsed);
    } catch (e) {
      return dateStr;
    }
  }

  String _formatDateTimeForApi(String dtStr) {
    if (dtStr.trim().isEmpty) return dtStr;

    // Pattern for already formatted 'YYYY-MM-DD HH:MM:SS'
    if (RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$').hasMatch(dtStr)) {
      return dtStr;
    }
    
    // Pattern for 'YYYY-MM-DD HH:MM'
    if (RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$').hasMatch(dtStr)) {
      return '$dtStr:00';
    }

    try {
      // Parse "Wednesday July 01, 2026 13:00:00"
      final format = DateFormat("EEEE MMMM dd, yyyy HH:mm:ss");
      final parsed = format.parse(dtStr);
      return DateFormat('yyyy-MM-dd HH:mm:ss').format(parsed);
    } catch (e) {
      return dtStr; // Fallback
    }
  }
}

// ==========================================================
// PROVIDER
// ==========================================================

final addEditCourtControllerProvider =
    NotifierProvider<AddEditCourtController, AddEditCourtState>(
      AddEditCourtController.new,
    );

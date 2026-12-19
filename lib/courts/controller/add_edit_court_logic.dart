import 'package:smart_sports/courts/add_court_schedule/models/court_schedule_response.dart';

class AddEditCourtLogic {
  static void mapApiToState({
    required CourtScheduleResponse response,
    required List<Map<String, dynamic>> courts,
    required List<Map<String, dynamic>> coaches,
    required Map<String, String> billingRates,
    required List<Map<String, dynamic>> sponsorships,
    required Function(bool) setGuestSeating,
    required Function(String) setCapacity,
  }) {
    final schedulesData = response.schedules;
    if (schedulesData == null) return;

    courts.clear();

    for (final court in schedulesData.schedules) {
      final List<Map<String, dynamic>> normalSlots = [];
      final List<Map<String, dynamic>> privilegeSlots = [];

      for (final slotDetail in court.slotDetails) {
        for (final slot in slotDetail.slots) {
          final normalStart = _formatForDisplay(slot.startTime);
          final normalEnd = _formatForDisplay(slot.endTime);

          normalSlots.add({
            'slotId': slot.id,
            'day': slot.scheduleDay,
            'startTime': normalStart,
            'endTime': normalEnd,
            'slotStartDate': slotDetail.slotStartDate,
            'slotEndDate': slotDetail.slotEndDate,
            'isPrivilege': 0,
          });

          if (slot.isPrivilegeSlot == 1) {
            privilegeSlots.add({
              'slotId': slot.id,
              'day': slot.scheduleDay,
              'startTime': _formatForDisplay(slot.startTime),
              'endTime': _formatForDisplay(slot.endTime),
              'preStartTime': _formatForDisplay(slot.preStartTime),
              'preEndTime': _formatForDisplay(slot.preEndTime),
              'slotStartDate': slotDetail.slotStartDate,
              'slotEndDate': slotDetail.slotEndDate,
              'isPrivilege': 1,
            });
          }
        }
      }

      courts.add({
        'courtId': court.courtNo,
        'courtNumber': court.courtNo.toString(),
        'isIndoor': court.sportsType?.toLowerCase() == 'indoor',
        'courtImage': court.courtImage,
        'discount': court.discount.toString(),
        "breakAfterBooking": (court.breakAfterEachBooking ?? 0) > 0,
        "breakMinutes": court.breakAfterEachBooking?.toString() ?? '0',
        'maxPlayers': court.maxPlayers.toString(),
        'maxTeams': court.maxTeams.toString(),
        'status': court.status,
        'isDeleted': court.isDeleted,
        'courtEndDate': court.courtEndDate ?? '',
        'scheduleType': court.sportsType ?? '',
        'fromDatetime': court.courtEndDate ?? '',
        'toDatetime': court.courtEndDate ?? '',
        'note': court.courtNo ?? '',
        'schedules': normalSlots,
        'privilegeSlots': privilegeSlots,
      });
    }

    coaches.clear();
    billingRates.clear();

    setGuestSeating(schedulesData.billing?.guestSeating == '1');
    setCapacity(schedulesData.billing?.capacity ?? '0');

    sponsorships.clear();

    for (final offer in schedulesData.myOffer) {
      sponsorships.add({
        'type': offer.type,
        'inclusions': offer.inclusions,
        'roles': offer.applicableToRole,
        'currency': offer.currency,
        'perBooking': offer.perBookingAmt.toString(),
        'perDay': offer.perDayAmt.toString(),
        'perWeek': offer.perWeekAmt.toString(),
        'perMonth': offer.perMonthAmt.toString(),
        'perYear': offer.perYearAmt.toString(),
      });
    }
  }

  static Map<String, dynamic> buildRequest({
    required int branchId,
    required int sportId,
    required List<Map<String, dynamic>> courts,
    required List<Map<String, dynamic>> coaches,
    required Map<String, String> billingRates,
    required bool guestSeatingAvailable,
    required String capacity,
    required List<Map<String, dynamic>> sponsorships,
  }) {
    return {
      "branch_id": branchId,
      "sport_id": sportId,
      "schedules": courts.map((court) {
        final normalSlots = List<Map<String, dynamic>>.from(court['schedules'] ?? []);
        final privilegeSlots = List<Map<String, dynamic>>.from(
          court['privilegeSlots'] ?? [],
        );

        final Map<int, Map<String, dynamic>> mergedSlotsById = {};
        final List<Map<String, dynamic>> newSlots = [];

        for (final slot in normalSlots) {
          final slotId = slot['slotId'];

          final slotBody = {
            "id": ?slotId,
            "schedule_day": slot['day'],
            "start_time": _normalizeTime(slot['startTime']),
            "end_time": _normalizeTime(slot['endTime']),
            "is_privilege_slot": 0,
          };

          if (slotId != null) {
            mergedSlotsById[slotId] = slotBody;
          } else {
            newSlots.add(slotBody);
          }
        }

        for (final slot in privilegeSlots) {
          final slotId = slot['slotId'];
          final preStart = _normalizeTime(slot['preStartTime'] ?? slot['startTime']);
          final preEnd = _normalizeTime(slot['preEndTime'] ?? slot['endTime']);

          if (!_isEndAfterStart(preStart, preEnd)) {
            throw Exception("Pre-end time must be after pre-start time");
          }

          if (slotId != null && mergedSlotsById.containsKey(slotId)) {
            mergedSlotsById[slotId]!.addAll({
              "is_privilege_slot": 1,
              "pre_start_time": preStart,
              "pre_end_time": preEnd,
            });
          } else {
            newSlots.add({
              "id": ?slotId,
              "schedule_day": slot['day'],
              "start_time": preStart,
              "end_time": preEnd,
              "is_privilege_slot": 1,
              "pre_start_time": preStart,
              "pre_end_time": preEnd,
            });
          }
        }

        return {
          if (court['courtId'] != null) "court_id": court['courtId'],
          "court_no": int.tryParse(court['courtNumber'] ?? "0") ?? 0,
          "court_name": "Court ${court['courtNumber']}",
          "sports_type": court['isIndoor'] == true ? "indoor" : "outdoor",
          "discount": int.tryParse(court['discount'] ?? "0") ?? 0,
          "is_break_after_each_booking": court['breakAfterBooking'] ?? false,
          "break_after_each_booking": int.tryParse(court['breakMinutes'] ?? "0") ?? 0,
          "is_player_limit": true,
          "max_players": int.tryParse(court['maxPlayers'] ?? "0") ?? 0,
          "is_team_limit": true,
          "max_teams": int.tryParse(court['maxTeams'] ?? "0") ?? 0,
          "status": court['status']?.toString().toLowerCase() ?? "available",
          "is_schedule_same": false,
          "is_repeat_schedule_for_other_courts": false,
          "slot_details": [...mergedSlotsById.values, ...newSlots],
        };
      }).toList(),
      "coaches": coaches.map((coach) {
        return {
          "coach_id": coach['coachId'],
          "is_block": coach['isBlocked'],
          "note": coach['note'] ?? "",
        };
      }).toList(),
      "billing": {
        "billing_meter": billingRates.entries.map((e) {
          return {
            "billing_meter": _mapBillingKeyToId(e.key),
            "billing_type": e.key,
            "charges": int.tryParse(e.value) ?? 0,
          };
        }).toList(),
        "guest_seating": guestSeatingAvailable ? "1" : "0",
        "capacity": capacity,
      },
      "my_offer": sponsorships.map((offer) {
        return {
          "type": offer['type'],
          "applicable_to_role": offer['roles'] ?? [],
          "inclusions": offer['inclusions'],
          "currency": offer['currency'],
          "per_booking_amt": int.tryParse(offer['perBooking'] ?? "0") ?? 0,
          "per_day_amt": int.tryParse(offer['perDay'] ?? "0") ?? 0,
          "per_week_amt": int.tryParse(offer['perWeek'] ?? "0") ?? 0,
          "per_month_amt": int.tryParse(offer['perMonth'] ?? "0") ?? 0,
          "per_year_amt": int.tryParse(offer['perYear'] ?? "0") ?? 0,
        };
      }).toList(),
    };
  }

  static String? _formatForDisplay(String? time) {
    if (time == null || time.isEmpty) return null;
    final parts = time.split(":");
    if (parts.length < 2) return time;
    return "${parts[0]}:${parts[1]}";
  }

  static int _mapBillingKeyToId(String key) {
    switch (key) {
      case 'Per 30 Min':
        return 1;
      case 'Per Hour':
        return 2;
      case 'Per Day':
        return 3;
      case 'Per Week':
        return 4;
      case 'Per Month':
        return 5;
      default:
        return 0;
    }
  }

  static String _normalizeTime(String? time) {
    if (time == null || time.isEmpty) return "00:00";
    final parts = time.split(":");
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return "${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}";
  }

  static bool _isEndAfterStart(String start, String end) {
    final s = start.split(":");
    final e = end.split(":");

    final startMinutes = (int.parse(s[0]) * 60) + int.parse(s[1]);
    final endMinutes = (int.parse(e[0]) * 60) + int.parse(e[1]);

    return endMinutes > startMinutes;
  }
}

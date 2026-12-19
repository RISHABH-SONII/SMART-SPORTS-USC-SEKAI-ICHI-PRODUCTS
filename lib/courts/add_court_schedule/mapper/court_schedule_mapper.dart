import 'dart:math' as math;
import '../models/court_schedule_response.dart';
import '../models/court_schedule_ui_model.dart';

class CourtScheduleUiData {
  const CourtScheduleUiData({
    required this.courts,
    required this.offers,
    required this.billing,
    required this.coaches,
  });

  final List<CourtModel> courts;
  final List<Map<String, dynamic>> offers;
  final Map<String, dynamic> billing;
  final List<Map<String, dynamic>> coaches;
}

class CourtScheduleMapper {
  static CourtScheduleUiData fromResponse(CourtScheduleResponse response) {
    final data = response.schedules;

    if (data == null) {
      return const CourtScheduleUiData(
        courts: [],
        offers: [],
        billing: {},
        coaches: [],
      );
    }

    return CourtScheduleUiData(
      courts: _mapCourts(data.schedules),
      offers: _mapOffers(data.myOffer),
      billing: _mapBilling(data.billing),

      // GET response key is block_coaches.
      // If backend sends coaches instead, fallback to coaches.
      coaches: data.blockCoaches.isNotEmpty
          ? _mapCoaches(data.blockCoaches)
          : _mapCoaches(data.coaches),
    );
  }

  static List<CourtModel> _mapCourts(List<CourtScheduleItem> apiCourts) {
    return apiCourts.map((court) {
      return CourtModel(
        courtId: court.courtId,
        courtNumber: court.courtNo?.toString() ?? '',
        type: _formatCourtTypeForUi(court.sportsType),
        discount: court.discount?.toString() ?? '',

        existingImageUrl: court.courtImage ?? '',
        isScheduleSame: (court.isScheduleSame ?? 0) == 1,
        sameAsCourtNo: court.courtName ?? '',

        repeatScheduleForOtherCourts:
            (court.isRepeatScheduleForOtherCourts ?? 0) == 1,

        breakAfterBooking:
            court.isBreakAfterEachBooking ??
            ((court.breakAfterEachBooking ?? 0) > 0),
        breakMinutes: court.breakAfterEachBooking?.toString() ?? '',
        // Lock field if a value was loaded from the API.
        breakEditEnabled: (court.breakAfterEachBooking ?? 0) == 0,

        isPlayerLimit: court.isPlayerLimit ?? ((court.maxPlayers ?? 0) > 0),
        maxPlayers: court.maxPlayers?.toString() ?? '',
        playerEditEnabled: (court.maxPlayers ?? 0) == 0,

        isTeamLimit: court.isTeamLimit ?? ((court.maxTeams ?? 0) > 0),
        maxTeams: court.maxTeams?.toString() ?? '',
        teamEditEnabled: (court.maxTeams ?? 0) == 0,

        status: _formatStatusForUi(court.status),

        schedules: _mapSchedules(court.slotDetails),

        scheduleType: court.scheduleType ?? '',
        fromDateTime: court.fromDatetime ?? '',
        toDateTime: court.toDatetime ?? '',
        note: court.note ?? '',

        isDeleted: (court.isDeleted ?? 0) == 1,
      );
    }).toList();
  }

  static List<ScheduleModel> _mapSchedules(List<SlotDetail> slotDetails) {
    return slotDetails.map((slotGroup) {
      return ScheduleModel(
        scheduleId: null,
        startDate: slotGroup.slotStartDate ?? '',
        endDate: slotGroup.slotEndDate ?? '',
        days: _mapDayTimes(slotGroup.slots),
        isDeleted: false,
      );
    }).toList();
  }

  static List<DayTimeModel> _mapDayTimes(List<SlotItem> slots) {
    return slots.map((slot) {
      final preStart = _formatTime(slot.preStartTime);
      final preEnd = _formatTime(slot.preEndTime);
      final hasPrivilegeTimes = preStart.isNotEmpty && preEnd.isNotEmpty;
      final isPrivilege = (slot.isPrivilegeSlot ?? 0) == 1 || hasPrivilegeTimes;

      return DayTimeModel(
        slotId: slot.id,
        day: slot.scheduleDay ?? '',
        startTime: _formatTime(slot.startTime),
        endTime: _formatTime(slot.endTime),
        isPrivilegeSlot: isPrivilege,
        preStartTime: preStart,
        preEndTime: preEnd,
      );
    }).toList();
  }

  static List<Map<String, dynamic>> _mapOffers(List<MyOffer> offers) {
    return offers.map((offer) {
      return {
        'type': offer.type ?? '',
        'applicable_to_role': _parseRoles(offer.applicableToRole),
        'inclusions': offer.inclusions ?? '',
        'currency': offer.currency ?? '',
        'per_booking_amt': offer.perBookingAmt ?? 0,
        'per_day_amt': offer.perDayAmt ?? 0,
        'per_week_amt': offer.perWeekAmt ?? 0,
        'per_month_amt': offer.perMonthAmt ?? 0,
        'per_year_amt': offer.perYearAmt ?? 0,
      };
    }).toList();
  }

  static Map<String, dynamic> _mapBilling(Billing? billing) {
    if (billing == null) return {};

    return {
      'billing_meter': billing.billingMeter.map((meter) {
        return {
          'billing_meter': meter.billingMeter ?? 0,
          'billing_type': meter.billingType ?? '',
          'charges': meter.charges ?? 0,
        };
      }).toList(),
      'guest_seating': _toInt(billing.guestSeating),
      'capacity': math.max(1, _toInt(billing.capacity)),
    };
  }

  static List<Map<String, dynamic>> _mapCoaches(List<BlockCoach> coaches) {
    return coaches.map((coach) {
      return {
        'coach_id': coach.coachId ?? 0,
        'is_block': coach.isBlock ?? false,
        'note': coach.note ?? '',
      };
    }).toList();
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static List<String> _parseRoles(dynamic roles) {
    if (roles == null) return [];

    if (roles is List) {
      return roles
          .map((e) => e.toString())
          .where((e) => e.trim().isNotEmpty)
          .toList();
    }

    if (roles is String) {
      if (roles.isEmpty) return [];

      return roles
          .replaceAll('[', '')
          .replaceAll(']', '')
          .replaceAll('"', '')
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return [];
  }

  static String _formatTime(String? time) {
    if (time == null || time.isEmpty) return '';

    final parts = time.split(':');
    if (parts.length < 2) return time;

    return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
  }

  static String _formatCourtTypeForUi(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'indoor':
        return 'Indoor';
      case 'outdoor':
        return 'Outdoor';
      default:
        return '';
    }
  }

  static String _formatStatusForUi(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'available':
        return 'Available';
      case 'maintenance':
        return 'Maintenance';
      case 'unavailable':
        return 'Unavailable';
      default:
        return '';
    }
  }
}

import '../slots_response.dart' show CalendarData, CourtCalendarPagination, CourtMetaSlot;
import 'court_full_slots_response_model.dart';
import 'court_schedule_response_model.dart';

class CourtShowByIdResponse {
  final bool success;
  final String message;
  final CourtShowCourtDetail? court;
  final List<CalendarData> calendarDetails;
  final CourtCalendarPagination? calendarPagination;
  final CourtScheduleResponseModel? slots;
  final CourtFullSlotsResponseModel? fullSlots;

  const CourtShowByIdResponse({
    required this.success,
    required this.message,
    this.court,
    this.calendarDetails = const [],
    this.calendarPagination,
    this.slots,
    this.fullSlots,
  });

  factory CourtShowByIdResponse.fromJson(
    Map<String, dynamic> json, {
    String? selectedDate,
  }) {
    final court = json['court'];
    final slots = json['slots'];
    final fullSlots = json['full_slots'];
    var calendar = json['calendar_details'] ?? json['calendar'];
    if (calendar == null && court is Map) {
      calendar = court['calendar_details'] ?? court['calendar'];
    }
    final pagination =
        (calendar is Map ? calendar['pagination'] : null) ??
        json['pagination'] ??
        (court is Map ? court['pagination'] : null);
    if (calendar is Map) calendar = calendar['calendar'];

    return CourtShowByIdResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      court: court is Map<String, dynamic>
          ? CourtShowCourtDetail.fromJson(court)
          : null,
      calendarDetails: calendar is List
          ? calendar
                .whereType<Map<String, dynamic>>()
                .map(CalendarData.fromJson)
                .toList()
          : const [],
      calendarPagination: pagination is Map<String, dynamic>
          ? CourtCalendarPagination.fromJson(pagination)
          : null,
      slots: slots is Map<String, dynamic>
          ? CourtScheduleResponseModel.fromJson(
              slots,
              selectedDate: selectedDate,
            )
          : null,
      fullSlots: fullSlots is Map<String, dynamic>
          ? CourtFullSlotsResponseModel.fromJson(fullSlots)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'message': message,
    'court': court?.toJson(),
    'calendar_details': {
      'calendar': calendarDetails.map((day) => day.toJson()).toList(),
      if (calendarPagination != null)
        'pagination': calendarPagination!.toJson(),
    },
    'slots': slots?.toJson(),
    'full_slots': fullSlots?.toJson(),
  };
}

class CourtShowCourtDetail {
  final int id;
  final int userId;
  final int courtNo;
  final String? courtImg;
  final int maxPlayers;
  final int maxTeams;
  final int scheduleId;
  final String scheduleStatus;
  final String courtImgUrl;
  final List<dynamic> coaches;
  final CourtShowScheduleDetail? schedule;
  final List<CourtMetaSlot> schedules;
  final String? guestSeatingCapacity;
  final String? shareUrl;
  final String? courtName;
  final String? clubLogoUrl;
  final String? branchCurrency;

  CourtShowCourtDetail({
    required this.id,
    required this.userId,
    required this.courtNo,
    this.courtImg,
    required this.maxPlayers,
    required this.maxTeams,
    required this.scheduleId,
    required this.scheduleStatus,
    required this.courtImgUrl,
    required this.coaches,
    this.schedule,
    this.schedules = const [],
    this.guestSeatingCapacity,
    this.shareUrl,
    this.courtName,
    this.clubLogoUrl,
    this.branchCurrency,
  });

  factory CourtShowCourtDetail.fromJson(Map<String, dynamic> json) {
    final rawSchedules = json['schedules'] ?? json['slots'];
    return CourtShowCourtDetail(
      id: _toInt(json['id']),
      userId: _toInt(json['user_id']),
      courtNo: _toInt(json['court_no']),
      courtImg: json['court_img']?.toString(),
      maxPlayers: _toInt(json['max_players']),
      maxTeams: _toInt(json['max_teams']),
      scheduleId: _toInt(json['schedule_id']),
      scheduleStatus: json['schedule_status']?.toString() ?? '',
      courtImgUrl: json['court_img_url']?.toString() ?? '',
      coaches: json['coaches'] as List<dynamic>? ?? [],
      schedule: json['schedule'] != null
          ? CourtShowScheduleDetail.fromJson(
              json['schedule'] as Map<String, dynamic>,
            )
          : null,
      schedules: rawSchedules is List
          ? rawSchedules
                .whereType<Map<String, dynamic>>()
                .where(
                  (slot) =>
                      slot['is_deleted']?.toString() != '1' &&
                      slot['is_activated']?.toString() != '0',
                )
                .map(CourtMetaSlot.fromJson)
                .where(
                  (slot) =>
                      slot.startTime.isNotEmpty && slot.endTime.isNotEmpty,
                )
                .toList()
          : const [],
      guestSeatingCapacity: json['guest_seating_capacity']?.toString(),
      shareUrl: json['share_url']?.toString(),
      courtName: json['court_name']?.toString(),
      clubLogoUrl: json['club_logo_url']?.toString(),
      branchCurrency: json['branch_currency']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'court_no': courtNo,
      'court_img': courtImg,
      'max_players': maxPlayers,
      'max_teams': maxTeams,
      'schedule_id': scheduleId,
      'schedule_status': scheduleStatus,
      'court_img_url': courtImgUrl,
      'coaches': coaches,
      'schedule': schedule?.toJson(),
      'schedules': schedules.map((slot) => slot.toJson()).toList(),
      'guest_seating_capacity': guestSeatingCapacity,
      'share_url': shareUrl,
      'court_name': courtName,
      'club_logo_url': clubLogoUrl,
      'branch_currency': branchCurrency,
    };
  }
}

class CourtShowScheduleDetail {
  final int id;
  final String capacity;
  final String guestSeating;
  final int userId;
  final int? branchId;

  CourtShowScheduleDetail({
    required this.id,
    required this.capacity,
    required this.guestSeating,
    required this.userId,
    this.branchId,
  });

  factory CourtShowScheduleDetail.fromJson(Map<String, dynamic> json) {
    return CourtShowScheduleDetail(
      id: _toInt(json['id']),
      capacity: json['capacity']?.toString() ?? '',
      guestSeating: json['guest_seating']?.toString() ?? '',
      userId: _toInt(json['user_id']),
      branchId: int.tryParse(json['branch_id']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'capacity': capacity,
      'guest_seating': guestSeating,
      'user_id': userId,
      'branch_id': branchId,
    };
  }
}

int _toInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

import 'package:json_annotation/json_annotation.dart';

part 'check_court_booking_request.g.dart';

@JsonSerializable(explicitToJson: true)
class CheckCourtBookingRequest {
  @JsonKey(name: 'branch_id')
  final int branchId;

  @JsonKey(name: 'sport_id')
  final int sportId;

  final List<CheckCourtSchedule> schedules;

  CheckCourtBookingRequest({
    required this.branchId,
    required this.sportId,
    required this.schedules,
  });

  factory CheckCourtBookingRequest.fromJson(Map<String, dynamic> json) =>
      _$CheckCourtBookingRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CheckCourtBookingRequestToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CheckCourtSchedule {
  @JsonKey(name: 'court_id')
  final int courtId;

  @JsonKey(name: 'court_no')
  final int courtNo;

  @JsonKey(name: 'slot_start_date')
  final String slotStartDate;

  final List<CheckCourtSlot> slots;

  CheckCourtSchedule({
    required this.courtId,
    required this.courtNo,
    required this.slotStartDate,
    required this.slots,
  });

  factory CheckCourtSchedule.fromJson(Map<String, dynamic> json) =>
      _$CheckCourtScheduleFromJson(json);

  Map<String, dynamic> toJson() => _$CheckCourtScheduleToJson(this);
}

@JsonSerializable(includeIfNull: false)
class CheckCourtSlot {
  @JsonKey(name: 'schedule_day')
  final String scheduleDay;

  @JsonKey(name: 'start_time')
  final String startTime;

  @JsonKey(name: 'end_time')
  final String endTime;

  @JsonKey(name: 'is_privilege_slot')
  final int isPrivilegeSlot;

  @JsonKey(name: 'pre_start_time')
  final String? preStartTime;

  @JsonKey(name: 'pre_end_time')
  final String? preEndTime;

  CheckCourtSlot({
    required this.scheduleDay,
    required this.startTime,
    required this.endTime,
    required this.isPrivilegeSlot,
    this.preStartTime,
    this.preEndTime,
  });

  factory CheckCourtSlot.fromJson(Map<String, dynamic> json) =>
      _$CheckCourtSlotFromJson(json);

  Map<String, dynamic> toJson() => _$CheckCourtSlotToJson(this);
}
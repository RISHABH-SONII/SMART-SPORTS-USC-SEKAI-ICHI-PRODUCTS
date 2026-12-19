import 'dart:convert';
import 'package:json_annotation/json_annotation.dart';

part 'court_schedule_response.g.dart';

CourtScheduleResponse courtScheduleResponseFromJson(String str) =>
    CourtScheduleResponse.fromJson(json.decode(str));

String courtScheduleResponseToJson(CourtScheduleResponse data) =>
    json.encode(data.toJson());

/// Safely parses court_no which the API returns as a String ("1") or int (1).
int? _courtNoFromJson(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

@JsonSerializable(explicitToJson: true)
class CourtScheduleResponse {
  final bool success;
  final String message;
  final CourtScheduleData? schedules;

  CourtScheduleResponse({
    required this.success,
    required this.message,
    this.schedules,
  });

  factory CourtScheduleResponse.fromJson(Map<String, dynamic> json) =>
      _$CourtScheduleResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CourtScheduleResponseToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CourtScheduleData {
  @JsonKey(name: 'branch_id')
  final int? branchId;

  @JsonKey(name: 'branch_avg_rating')
  final num? branchAvgRating;

  @JsonKey(name: 'sport_id')
  final int? sportId;

  // ✅ API may return:
  // schedules: []
  // OR
  // schedules: { "2": {...}, "3": {...} }
  @JsonKey(
    name: 'schedules',
    fromJson: _courtSchedulesFromJson,
    toJson: _courtSchedulesToJson,
  )
  final List<CourtScheduleItem> schedules;

  // ✅ Response API key
  @JsonKey(name: 'block_coaches', defaultValue: [])
  final List<BlockCoach> blockCoaches;

  // ✅ Update request API key
  @JsonKey(name: 'coaches', defaultValue: [])
  final List<BlockCoach> coaches;

  final Billing? billing;

  @JsonKey(name: 'my_offer', defaultValue: [])
  final List<MyOffer> myOffer;

  CourtScheduleData({
    this.branchId,
    this.branchAvgRating,
    this.sportId,
    required this.schedules,
    this.blockCoaches = const [],
    this.coaches = const [],
    this.billing,
    required this.myOffer,
  });

  factory CourtScheduleData.fromJson(Map<String, dynamic> json) =>
      _$CourtScheduleDataFromJson(json);

  Map<String, dynamic> toJson() => _$CourtScheduleDataToJson(this);
}

List<CourtScheduleItem> _courtSchedulesFromJson(dynamic value) {
  // Case 1: schedules: []
  if (value is List) {
    return value
        .whereType<Map<String, dynamic>>()
        .map(CourtScheduleItem.fromJson)
        .toList();
  }

  // Case 2: schedules: { "2": {...}, "3": {...} }
  if (value is Map) {
    return value.values
        .whereType<Map<String, dynamic>>()
        .map(CourtScheduleItem.fromJson)
        .toList();
  }

  return [];
}

dynamic _courtSchedulesToJson(List<CourtScheduleItem> value) {
  return value.map((e) => e.toJson()).toList();
}

@JsonSerializable(explicitToJson: true)
class CourtScheduleItem {
  @JsonKey(name: 'court_id')
  final int? courtId;

  @JsonKey(name: 'court_no', fromJson: _courtNoFromJson)
  final int? courtNo;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'court_image')
  final String? courtImage;

  @JsonKey(name: 'sports_type')
  final String? sportsType;

  final int? discount;

  // ✅ For index 0, is_schedule_same is always false (0)
  // ✅ For other courts, if using another court schedule, pass 1
  @JsonKey(name: 'is_schedule_same')
  final int? isScheduleSame;

  // ✅ For index 0, court_name is always empty
  // ✅ If is_schedule_same = 1, pass another court_no here, not current court_no
  @JsonKey(name: 'court_name')
  final String? courtName;

  // ✅ Break after each booking switch value
  @JsonKey(name: 'is_break_after_each_booking')
  final bool? isBreakAfterEachBooking;

  @JsonKey(name: 'break_after_each_booking')
  final int? breakAfterEachBooking;

  // ✅ Player limit switch value
  @JsonKey(name: 'is_player_limit')
  final bool? isPlayerLimit;

  @JsonKey(name: 'max_players')
  final int? maxPlayers;

  // ✅ Team limit switch value
  @JsonKey(name: 'is_team_limit')
  final bool? isTeamLimit;

  @JsonKey(name: 'max_teams')
  final int? maxTeams;

  final String? status;

  @JsonKey(name: 'court_end_date')
  final String? courtEndDate;

  // ✅ Only for index 0 / repeat schedule flow
  // ✅ If enabled, repeat same schedule for all other courts
  @JsonKey(name: 'is_repeat_schedule_for_other_courts')
  final int? isRepeatScheduleForOtherCourts;

  @JsonKey(name: 'slot_details', defaultValue: [])
  final List<SlotDetail> slotDetails;

  // ✅ Optional maintenance/unavailable fields
  @JsonKey(name: 'schedule_type')
  final String? scheduleType;

  @JsonKey(name: 'from_datetime')
  final String? fromDatetime;

  @JsonKey(name: 'to_datetime')
  final String? toDatetime;

  final String? note;

  CourtScheduleItem({
    this.courtId,
    this.courtNo,
    this.isDeleted,
    this.courtImage,
    this.sportsType,
    this.discount,
    this.isScheduleSame,
    this.courtName,
    this.isBreakAfterEachBooking,
    this.breakAfterEachBooking,
    this.isPlayerLimit,
    this.maxPlayers,
    this.isTeamLimit,
    this.maxTeams,
    this.status,
    this.courtEndDate,
    this.isRepeatScheduleForOtherCourts,
    required this.slotDetails,
    this.scheduleType,
    this.fromDatetime,
    this.toDatetime,
    this.note,
  });

  factory CourtScheduleItem.fromJson(Map<String, dynamic> json) =>
      _$CourtScheduleItemFromJson(json);

  Map<String, dynamic> toJson() => _$CourtScheduleItemToJson(this);
}

@JsonSerializable(explicitToJson: true)
class SlotDetail {
  // ✅ Before updating, retrieve date from Check Court Booking API
  // ✅ If API does not return date, use current date
  @JsonKey(name: 'slot_start_date')
  final String? slotStartDate;

  // ✅ Before updating, retrieve date from Check Court Booking API
  @JsonKey(name: 'slot_end_date')
  final String? slotEndDate;

  @JsonKey(name: 'slots', defaultValue: [])
  final List<SlotItem> slots;

  SlotDetail({this.slotStartDate, this.slotEndDate, required this.slots});

  factory SlotDetail.fromJson(Map<String, dynamic> json) =>
      _$SlotDetailFromJson(json);

  Map<String, dynamic> toJson() => _$SlotDetailToJson(this);
}

@JsonSerializable()
class SlotItem {
  final int? id;

  @JsonKey(name: 'schedule_day')
  final String? scheduleDay;

  @JsonKey(name: 'start_time')
  final String? startTime;

  @JsonKey(name: 'end_time')
  final String? endTime;

  // ✅ 1 = privilege slot, 0 = normal slot
  @JsonKey(name: 'is_privilege_slot')
  final int? isPrivilegeSlot;

  // ✅ Required only when is_privilege_slot = 1
  @JsonKey(name: 'pre_start_time')
  final String? preStartTime;

  // ✅ Required only when is_privilege_slot = 1
  @JsonKey(name: 'pre_end_time')
  final String? preEndTime;

  SlotItem({
    this.id,
    this.scheduleDay,
    this.startTime,
    this.endTime,
    this.isPrivilegeSlot,
    this.preStartTime,
    this.preEndTime,
  });

  factory SlotItem.fromJson(Map<String, dynamic> json) =>
      _$SlotItemFromJson(json);

  Map<String, dynamic> toJson() => _$SlotItemToJson(this);
}

@JsonSerializable()
class BlockCoach {
  @JsonKey(name: 'coach_id')
  final int? coachId;

  @JsonKey(name: 'is_block')
  final bool? isBlock;

  final String? note;

  BlockCoach({this.coachId, this.isBlock, this.note});

  factory BlockCoach.fromJson(Map<String, dynamic> json) =>
      _$BlockCoachFromJson(json);

  Map<String, dynamic> toJson() => _$BlockCoachToJson(this);
}

@JsonSerializable(explicitToJson: true)
class Billing {
  @JsonKey(name: 'billing_meter', defaultValue: [])
  final List<BillingMeter> billingMeter;

  @JsonKey(name: 'guest_seating')
  final dynamic guestSeating; // ✅ response String / request int

  final dynamic capacity; // ✅ response String / request int

  Billing({required this.billingMeter, this.guestSeating, this.capacity});

  factory Billing.fromJson(Map<String, dynamic> json) =>
      _$BillingFromJson(json);

  Map<String, dynamic> toJson() => _$BillingToJson(this);
}

@JsonSerializable()
class BillingMeter {
  @JsonKey(name: 'billing_meter')
  final int? billingMeter;

  // ✅ Response may contain billing_type
  @JsonKey(name: 'billing_type')
  final String? billingType;

  final int? charges;

  BillingMeter({this.billingMeter, this.billingType, this.charges});

  factory BillingMeter.fromJson(Map<String, dynamic> json) =>
      _$BillingMeterFromJson(json);

  Map<String, dynamic> toJson() => _$BillingMeterToJson(this);
}

@JsonSerializable()
class MyOffer {
  final String? type;

  // ✅ Request uses List<String>: ["Member", "Coach"]
  // ✅ Response may come as JSON String: "[\"Member\",\"Coach\"]"
  @JsonKey(name: 'applicable_to_role')
  final dynamic applicableToRole;

  final String? inclusions;
  final String? currency;

  @JsonKey(name: 'per_booking_amt')
  final int? perBookingAmt;

  @JsonKey(name: 'per_day_amt')
  final int? perDayAmt;

  @JsonKey(name: 'per_week_amt')
  final int? perWeekAmt;

  @JsonKey(name: 'per_month_amt')
  final int? perMonthAmt;

  @JsonKey(name: 'per_year_amt')
  final int? perYearAmt;

  MyOffer({
    this.type,
    this.applicableToRole,
    this.inclusions,
    this.currency,
    this.perBookingAmt,
    this.perDayAmt,
    this.perWeekAmt,
    this.perMonthAmt,
    this.perYearAmt,
  });

  factory MyOffer.fromJson(Map<String, dynamic> json) =>
      _$MyOfferFromJson(json);

  Map<String, dynamic> toJson() => _$MyOfferToJson(this);
}

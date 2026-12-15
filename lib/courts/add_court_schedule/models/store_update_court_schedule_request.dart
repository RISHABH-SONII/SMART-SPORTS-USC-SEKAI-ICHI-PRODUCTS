import 'dart:convert';
import 'package:json_annotation/json_annotation.dart';

part 'store_update_court_schedule_request.g.dart';

StoreUpdateCourtScheduleRequest storeUpdateCourtScheduleRequestFromJson(
    String str,
    ) =>
    StoreUpdateCourtScheduleRequest.fromJson(json.decode(str));

String storeUpdateCourtScheduleRequestToJson(
    StoreUpdateCourtScheduleRequest data,
    ) =>
    json.encode(data.toJson());

@JsonSerializable(explicitToJson: true)
class StoreUpdateCourtScheduleRequest {
  @JsonKey(name: 'branch_id')
  final int branchId;

  @JsonKey(name: 'sport_id')
  final int sportId;

  /// Court schedules list
  @JsonKey(name: 'schedules')
  final List<CourtScheduleRequest> schedules;

  /// Blocked coaches list
  @JsonKey(name: 'coaches')
  final List<CoachBlockRequest> coaches;

  /// Billing details
  @JsonKey(name: 'billing')
  final BillingRequest billing;

  /// Offers list
  @JsonKey(name: 'my_offer')
  final List<MyOfferRequest> myOffer;

  StoreUpdateCourtScheduleRequest({
    required this.branchId,
    required this.sportId,
    required this.schedules,
    required this.coaches,
    required this.billing,
    required this.myOffer,
  });

  factory StoreUpdateCourtScheduleRequest.fromJson(
      Map<String, dynamic> json,
      ) =>
      _$StoreUpdateCourtScheduleRequestFromJson(json);

  Map<String, dynamic> toJson() =>
      _$StoreUpdateCourtScheduleRequestToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CourtScheduleRequest {
  @JsonKey(name: 'court_no')
  final int courtNo;

  @JsonKey(name: 'sports_type')
  final String sportsType;

  @JsonKey(name: 'discount')
  final int discount;

  /// For index 0, always 0
  @JsonKey(name: 'is_schedule_same')
  final int isScheduleSame;

  /// For index 0, empty string.
  /// For other courts, pass another court_no as string.
  @JsonKey(name: 'court_name')
  final String courtName;

  @JsonKey(name: 'is_break_after_each_booking')
  final bool isBreakAfterEachBooking;

  @JsonKey(name: 'break_after_each_booking')
  final int breakAfterEachBooking;

  @JsonKey(name: 'is_player_limit')
  final bool isPlayerLimit;

  @JsonKey(name: 'max_players')
  final int maxPlayers;

  @JsonKey(name: 'is_team_limit')
  final bool isTeamLimit;

  @JsonKey(name: 'max_teams')
  final int maxTeams;

  /// available / maintenance / unavailable
  @JsonKey(name: 'status')
  final String status;

  /// Repeat same schedule for other courts
  @JsonKey(name: 'is_repeat_schedule_for_other_courts')
  final int? isRepeatScheduleForOtherCourts;

  @JsonKey(name: 'slot_details')
  final List<SlotDetailRequest> slotDetails;

  /// Optional closure / maintenance fields
  @JsonKey(name: 'schedule_type')
  final String? scheduleType;

  @JsonKey(name: 'from_datetime')
  final String? fromDateTime;

  @JsonKey(name: 'to_datetime')
  final String? toDateTime;

  @JsonKey(name: 'note')
  final String? note;

  CourtScheduleRequest({
    required this.courtNo,
    required this.sportsType,
    required this.discount,
    required this.isScheduleSame,
    required this.courtName,
    required this.isBreakAfterEachBooking,
    required this.breakAfterEachBooking,
    required this.isPlayerLimit,
    required this.maxPlayers,
    required this.isTeamLimit,
    required this.maxTeams,
    required this.status,
    this.isRepeatScheduleForOtherCourts,
    required this.slotDetails,
    this.scheduleType,
    this.fromDateTime,
    this.toDateTime,
    this.note,
  });

  factory CourtScheduleRequest.fromJson(Map<String, dynamic> json) =>
      _$CourtScheduleRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CourtScheduleRequestToJson(this);
}

@JsonSerializable(explicitToJson: true)
class SlotDetailRequest {
  /// Before update, get date from Check Court Booking API.
  /// If API does not return date, use current date.
  @JsonKey(name: 'slot_start_date')
  final String slotStartDate;

  /// Before update, get date from Check Court Booking API.
  @JsonKey(name: 'slot_end_date')
  final String slotEndDate;

  @JsonKey(name: 'slots')
  final List<SlotRequest> slots;

  SlotDetailRequest({
    required this.slotStartDate,
    required this.slotEndDate,
    required this.slots,
  });

  factory SlotDetailRequest.fromJson(Map<String, dynamic> json) =>
      _$SlotDetailRequestFromJson(json);

  Map<String, dynamic> toJson() => _$SlotDetailRequestToJson(this);
}

@JsonSerializable()
class SlotRequest {
  @JsonKey(name: 'schedule_day')
  final String scheduleDay;

  @JsonKey(name: 'start_time')
  final String startTime;

  @JsonKey(name: 'end_time')
  final String endTime;

  /// 1 = privilege slot, 0 = normal slot
  @JsonKey(name: 'is_privilege_slot')
  final int isPrivilegeSlot;

  /// Required only when is_privilege_slot = 1
  @JsonKey(name: 'pre_start_time')
  final String? preStartTime;

  /// Required only when is_privilege_slot = 1
  @JsonKey(name: 'pre_end_time')
  final String? preEndTime;

  SlotRequest({
    required this.scheduleDay,
    required this.startTime,
    required this.endTime,
    required this.isPrivilegeSlot,
    this.preStartTime,
    this.preEndTime,
  });

  factory SlotRequest.fromJson(Map<String, dynamic> json) =>
      _$SlotRequestFromJson(json);

  Map<String, dynamic> toJson() => _$SlotRequestToJson(this);
}

@JsonSerializable()
class CoachBlockRequest {
  @JsonKey(name: 'coach_id')
  final int coachId;

  @JsonKey(name: 'is_block')
  final bool isBlock;

  @JsonKey(name: 'note')
  final String note;

  CoachBlockRequest({
    required this.coachId,
    required this.isBlock,
    required this.note,
  });

  factory CoachBlockRequest.fromJson(Map<String, dynamic> json) =>
      _$CoachBlockRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CoachBlockRequestToJson(this);
}

@JsonSerializable(explicitToJson: true)
class BillingRequest {
  @JsonKey(name: 'billing_meter')
  final List<BillingMeterRequest> billingMeter;

  @JsonKey(name: 'guest_seating')
  final int guestSeating;

  @JsonKey(name: 'capacity')
  final int capacity;

  BillingRequest({
    required this.billingMeter,
    required this.guestSeating,
    required this.capacity,
  });

  factory BillingRequest.fromJson(Map<String, dynamic> json) =>
      _$BillingRequestFromJson(json);

  Map<String, dynamic> toJson() => _$BillingRequestToJson(this);
}

@JsonSerializable()
class BillingMeterRequest {
  @JsonKey(name: 'billing_meter')
  final int billingMeter;

  @JsonKey(name: 'charges')
  final int charges;

  BillingMeterRequest({
    required this.billingMeter,
    required this.charges,
  });

  factory BillingMeterRequest.fromJson(Map<String, dynamic> json) =>
      _$BillingMeterRequestFromJson(json);

  Map<String, dynamic> toJson() => _$BillingMeterRequestToJson(this);
}

@JsonSerializable()
class MyOfferRequest {
  @JsonKey(name: 'type')
  final String type;

  @JsonKey(name: 'applicable_to_role')
  final List<String> applicableToRole;

  @JsonKey(name: 'inclusions')
  final String inclusions;

  @JsonKey(name: 'currency')
  final String currency;

  @JsonKey(name: 'per_booking_amt')
  final int perBookingAmt;

  @JsonKey(name: 'per_day_amt')
  final int perDayAmt;

  @JsonKey(name: 'per_week_amt')
  final int perWeekAmt;

  @JsonKey(name: 'per_month_amt')
  final int perMonthAmt;

  @JsonKey(name: 'per_year_amt')
  final int perYearAmt;

  MyOfferRequest({
    required this.type,
    required this.applicableToRole,
    required this.inclusions,
    required this.currency,
    required this.perBookingAmt,
    required this.perDayAmt,
    required this.perWeekAmt,
    required this.perMonthAmt,
    required this.perYearAmt,
  });

  factory MyOfferRequest.fromJson(Map<String, dynamic> json) =>
      _$MyOfferRequestFromJson(json);

  Map<String, dynamic> toJson() => _$MyOfferRequestToJson(this);
}
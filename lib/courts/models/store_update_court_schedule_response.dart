import 'dart:convert';
import 'package:json_annotation/json_annotation.dart';

part 'store_update_court_schedule_response.g.dart';

StoreUpdateCourtScheduleResponse storeUpdateCourtScheduleResponseFromJson(
    String str,
    ) =>
    StoreUpdateCourtScheduleResponse.fromJson(json.decode(str));

String storeUpdateCourtScheduleResponseToJson(
    StoreUpdateCourtScheduleResponse data,
    ) =>
    json.encode(data.toJson());

@JsonSerializable()
class StoreUpdateCourtScheduleResponse {
  bool? success;
  String? message;
  StoreUpdateScheduleData? schedules;

  StoreUpdateCourtScheduleResponse({
    this.success,
    this.message,
    this.schedules,
  });

  factory StoreUpdateCourtScheduleResponse.fromJson(
      Map<String, dynamic> json,
      ) =>
      _$StoreUpdateCourtScheduleResponseFromJson(json);

  Map<String, dynamic> toJson() =>
      _$StoreUpdateCourtScheduleResponseToJson(this);
}

@JsonSerializable()
class StoreUpdateScheduleData {
  int? id;

  @JsonKey(name: 'user_id')
  int? userId;

  String? role;

  @JsonKey(name: 'branch_id')
  int? branchId;

  @JsonKey(name: 'sport_id')
  int? sportId;

  @JsonKey(name: 'billing_method_option1_id')
  int? billingMethodOption1Id;

  @JsonKey(name: 'billing_method_option1_value')
  int? billingMethodOption1Value;

  @JsonKey(name: 'billing_method_option2_id')
  int? billingMethodOption2Id;

  @JsonKey(name: 'billing_method_option2_value')
  int? billingMethodOption2Value;

  @JsonKey(name: 'billing_method_option3_id')
  int? billingMethodOption3Id;

  @JsonKey(name: 'billing_method_option3_value')
  int? billingMethodOption3Value;

  @JsonKey(name: 'billing_method_option4_id')
  int? billingMethodOption4Id;

  @JsonKey(name: 'billing_method_option4_value')
  int? billingMethodOption4Value;

  @JsonKey(name: 'billing_method_option5_id')
  int? billingMethodOption5Id;

  @JsonKey(name: 'billing_method_option5_value')
  int? billingMethodOption5Value;

  @JsonKey(name: 'guest_seating')
  String? guestSeating;

  String? capacity;

  @JsonKey(name: 'is_activated')
  int? isActivated;

  @JsonKey(name: 'is_deleted')
  int? isDeleted;

  @JsonKey(name: 'created_at')
  String? createdAt;

  @JsonKey(name: 'updated_at')
  String? updatedAt;

  @JsonKey(defaultValue: [])
  List<StoreUpdateCourt> courts;

  @JsonKey(defaultValue: [])
  List<StoreUpdateCoach> coaches;

  @JsonKey(defaultValue: [])
  List<StoreUpdateOffer> offers;

  StoreUpdateScheduleData({
    this.id,
    this.userId,
    this.role,
    this.branchId,
    this.sportId,
    this.billingMethodOption1Id,
    this.billingMethodOption1Value,
    this.billingMethodOption2Id,
    this.billingMethodOption2Value,
    this.billingMethodOption3Id,
    this.billingMethodOption3Value,
    this.billingMethodOption4Id,
    this.billingMethodOption4Value,
    this.billingMethodOption5Id,
    this.billingMethodOption5Value,
    this.guestSeating,
    this.capacity,
    this.isActivated,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    required this.courts,
    required this.coaches,
    required this.offers,
  });

  factory StoreUpdateScheduleData.fromJson(Map<String, dynamic> json) =>
      _$StoreUpdateScheduleDataFromJson(json);

  Map<String, dynamic> toJson() => _$StoreUpdateScheduleDataToJson(this);
}

@JsonSerializable()
class StoreUpdateCourt {
  int? id;

  @JsonKey(name: 'user_id')
  int? userId;

  @JsonKey(name: 'schedule_id')
  int? scheduleId;

  @JsonKey(name: 'court_no')
  int? courtNo;

  @JsonKey(name: 'is_repeat_schedule_for_other_courts')
  int? isRepeatScheduleForOtherCourts;

  @JsonKey(name: 'is_schedule_same')
  int? isScheduleSame;

  @JsonKey(name: 'court_name')
  String? courtName;

  @JsonKey(name: 'court_img')
  String? courtImg;

  @JsonKey(name: 'sports_type')
  String? sportsType;

  int? discount;

  @JsonKey(name: 'break_after_each_booking')
  int? breakAfterEachBooking;

  @JsonKey(name: 'max_players')
  int? maxPlayers;

  @JsonKey(name: 'max_teams')
  int? maxTeams;

  @JsonKey(name: 'schedule_status')
  String? scheduleStatus;

  @JsonKey(name: 'schedule_type')
  String? scheduleType;

  @JsonKey(name: 'from_datetime')
  String? fromDateTime;

  @JsonKey(name: 'to_datetime')
  String? toDateTime;

  String? note;

  @JsonKey(name: 'court_end_date')
  String? courtEndDate;

  @JsonKey(name: 'is_activated')
  int? isActivated;

  @JsonKey(name: 'is_deleted')
  int? isDeleted;

  @JsonKey(name: 'created_at')
  String? createdAt;

  @JsonKey(name: 'updated_at')
  String? updatedAt;

  @JsonKey(defaultValue: [])
  List<StoreUpdateSlot> slots;

  StoreUpdateCourt({
    this.id,
    this.userId,
    this.scheduleId,
    this.courtNo,
    this.isRepeatScheduleForOtherCourts,
    this.isScheduleSame,
    this.courtName,
    this.courtImg,
    this.sportsType,
    this.discount,
    this.breakAfterEachBooking,
    this.maxPlayers,
    this.maxTeams,
    this.scheduleStatus,
    this.scheduleType,
    this.fromDateTime,
    this.toDateTime,
    this.note,
    this.courtEndDate,
    this.isActivated,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    required this.slots,
  });

  factory StoreUpdateCourt.fromJson(Map<String, dynamic> json) =>
      _$StoreUpdateCourtFromJson(json);

  Map<String, dynamic> toJson() => _$StoreUpdateCourtToJson(this);
}

@JsonSerializable()
class StoreUpdateSlot {
  int? id;

  @JsonKey(name: 'user_id')
  int? userId;

  @JsonKey(name: 'schedule_id')
  int? scheduleId;

  @JsonKey(name: 'schedule_court_id')
  int? scheduleCourtId;

  @JsonKey(name: 'slot_start_date')
  String? slotStartDate;

  @JsonKey(name: 'slot_end_date')
  String? slotEndDate;

  @JsonKey(name: 'schedule_day')
  String? scheduleDay;

  @JsonKey(name: 'start_time')
  String? startTime;

  @JsonKey(name: 'end_time')
  String? endTime;

  @JsonKey(name: 'is_privilege_slot')
  int? isPrivilegeSlot;

  @JsonKey(name: 'privilege_start_time')
  String? privilegeStartTime;

  @JsonKey(name: 'privilege_end_time')
  String? privilegeEndTime;

  @JsonKey(name: 'is_activated')
  int? isActivated;

  @JsonKey(name: 'is_deleted')
  int? isDeleted;

  @JsonKey(name: 'created_at')
  String? createdAt;

  @JsonKey(name: 'updated_at')
  String? updatedAt;

  StoreUpdateSlot({
    this.id,
    this.userId,
    this.scheduleId,
    this.scheduleCourtId,
    this.slotStartDate,
    this.slotEndDate,
    this.scheduleDay,
    this.startTime,
    this.endTime,
    this.isPrivilegeSlot,
    this.privilegeStartTime,
    this.privilegeEndTime,
    this.isActivated,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory StoreUpdateSlot.fromJson(Map<String, dynamic> json) =>
      _$StoreUpdateSlotFromJson(json);

  Map<String, dynamic> toJson() => _$StoreUpdateSlotToJson(this);
}

@JsonSerializable()
class StoreUpdateCoach {
  int? id;

  @JsonKey(name: 'user_id')
  int? userId;

  @JsonKey(name: 'coach_id')
  int? coachId;

  String? note;

  @JsonKey(name: 'created_at')
  String? createdAt;

  @JsonKey(name: 'updated_at')
  String? updatedAt;

  StoreUpdateCoach({
    this.id,
    this.userId,
    this.coachId,
    this.note,
    this.createdAt,
    this.updatedAt,
  });

  factory StoreUpdateCoach.fromJson(Map<String, dynamic> json) =>
      _$StoreUpdateCoachFromJson(json);

  Map<String, dynamic> toJson() => _$StoreUpdateCoachToJson(this);
}

@JsonSerializable()
class StoreUpdateOffer {
  int? id;

  @JsonKey(name: 'user_id')
  int? userId;

  String? role;

  @JsonKey(name: 'schedule_id')
  int? scheduleId;

  String? type;

  @JsonKey(name: 'applicable_to_role')
  String? applicableToRole;

  String? inclusions;
  String? currency;

  @JsonKey(name: 'per_booking_amt')
  int? perBookingAmt;

  @JsonKey(name: 'per_day_amt')
  int? perDayAmt;

  @JsonKey(name: 'per_week_amt')
  int? perWeekAmt;

  @JsonKey(name: 'per_month_amt')
  int? perMonthAmt;

  @JsonKey(name: 'per_year_amt')
  int? perYearAmt;

  @JsonKey(name: 'is_deleted')
  int? isDeleted;

  @JsonKey(name: 'created_at')
  String? createdAt;

  @JsonKey(name: 'updated_at')
  String? updatedAt;

  StoreUpdateOffer({
    this.id,
    this.userId,
    this.role,
    this.scheduleId,
    this.type,
    this.applicableToRole,
    this.inclusions,
    this.currency,
    this.perBookingAmt,
    this.perDayAmt,
    this.perWeekAmt,
    this.perMonthAmt,
    this.perYearAmt,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory StoreUpdateOffer.fromJson(Map<String, dynamic> json) =>
      _$StoreUpdateOfferFromJson(json);

  Map<String, dynamic> toJson() => _$StoreUpdateOfferToJson(this);
}
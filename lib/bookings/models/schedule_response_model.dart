import 'package:json_annotation/json_annotation.dart';
import 'repeated_slots_response_model.dart' show RepeatedCoachDataModel;

part 'schedule_response_model.g.dart';

@JsonSerializable()
class ScheduleResponseModel {
  final bool? success;
  final String? date;
  final List<ScheduleModel>? schedules;

  /// Top-level general slot groups returned by is_multiple_repeated_slot=1
  final SlotGroupResponseModel? general;

  /// Top-level privilege slot groups returned by is_multiple_repeated_slot=1
  final SlotGroupResponseModel? privilege;

  @JsonKey(name: 'is_multiple_repeated_slot')
  final int? isMultipleRepeatedSlot;

  ScheduleResponseModel({
    this.success,
    this.date,
    this.schedules,
    this.general,
    this.privilege,
    this.isMultipleRepeatedSlot,
  });

  factory ScheduleResponseModel.fromJson(Map<String, dynamic> json) =>
      _$ScheduleResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$ScheduleResponseModelToJson(this);
}

/// Wrapper for available/waiting slot groups
@JsonSerializable()
class SlotGroupResponseModel {
  final List<SlotGroupModel>? available;
  final List<SlotGroupModel>? waiting;

  SlotGroupResponseModel({this.available, this.waiting});

  factory SlotGroupResponseModel.fromJson(Map<String, dynamic> json) =>
      _$SlotGroupResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$SlotGroupResponseModelToJson(this);
}

/// A single date-range group of slot amounts
@JsonSerializable()
class SlotGroupModel {
  @JsonKey(name: 'start_date')
  final String? startDate;

  @JsonKey(name: 'end_date')
  final String? endDate;

  final List<SlotAmountApiModel>? slots;

  SlotGroupModel({this.startDate, this.endDate, this.slots});

  factory SlotGroupModel.fromJson(Map<String, dynamic> json) =>
      _$SlotGroupModelFromJson(json);

  Map<String, dynamic> toJson() => _$SlotGroupModelToJson(this);
}

/// Individual court slot amount entry inside a SlotGroupModel
@JsonSerializable()
class SlotAmountApiModel {
  @JsonKey(name: 'court_id')
  final int? courtId;

  @JsonKey(name: 'no_slots')
  final int? noSlots;

  @JsonKey(name: 'per_slot_amt')
  final num? perSlotAmt;

  @JsonKey(name: 'total_amt')
  final num? totalAmt;

  final List<RepeatedCoachDataModel>? coaches;

  SlotAmountApiModel({
    this.courtId,
    this.noSlots,
    this.perSlotAmt,
    this.totalAmt,
    this.coaches,
  });

  factory SlotAmountApiModel.fromJson(Map<String, dynamic> json) =>
      _$SlotAmountApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$SlotAmountApiModelToJson(this);
}

@JsonSerializable()
class ScheduleBranchModel {
  final int? id;

  @JsonKey(name: 'club_name')
  final String? clubName;

  final String? currency;

  ScheduleBranchModel({
    this.id,
    this.clubName,
    this.currency,
  });

  factory ScheduleBranchModel.fromJson(Map<String, dynamic> json) =>
      _$ScheduleBranchModelFromJson(json);

  Map<String, dynamic> toJson() => _$ScheduleBranchModelToJson(this);
}

@JsonSerializable()
class ScheduleModel {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  final String? role;

  @JsonKey(name: 'branch_id')
  final int? branchId;

  @JsonKey(name: 'sport_id')
  final int? sportId;

  @JsonKey(name: 'guest_seating')
  final String? guestSeating;

  final String? capacity;

  @JsonKey(name: 'is_activated')
  final int? isActivated;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  final ScheduleBranchModel? branch;

  final List<CourtModel>? courts;

  ScheduleModel({
    this.id,
    this.userId,
    this.role,
    this.branchId,
    this.sportId,
    this.guestSeating,
    this.capacity,
    this.isActivated,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.branch,
    this.courts,
  });

  factory ScheduleModel.fromJson(Map<String, dynamic> json) =>
      _$ScheduleModelFromJson(json);

  Map<String, dynamic> toJson() => _$ScheduleModelToJson(this);
}

String? _courtNoFromJson(dynamic value) {
  if (value == null) return null;
  return value.toString();
}

dynamic _courtNoToJson(String? value) => value;

@JsonSerializable()
class CourtModel {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'schedule_id')
  final int? scheduleId;

  @JsonKey(name: 'court_no', fromJson: _courtNoFromJson, toJson: _courtNoToJson)
  final String? courtNo;

  @JsonKey(name: 'is_repeat_schedule_for_other_courts')
  final int? isRepeatScheduleForOtherCourts;

  @JsonKey(name: 'is_schedule_same')
  final int? isScheduleSame;

  @JsonKey(name: 'court_name')
  final String? courtName;

  @JsonKey(name: 'court_img')
  final String? courtImg;

  @JsonKey(name: 'sports_type')
  final String? sportsType;

  final int? discount;

  @JsonKey(name: 'break_after_each_booking')
  final int? breakAfterEachBooking;

  @JsonKey(name: 'max_players')
  final int? maxPlayers;

  @JsonKey(name: 'max_teams')
  final int? maxTeams;

  @JsonKey(name: 'schedule_status')
  final String? scheduleStatus;

  @JsonKey(name: 'from_datetime')
  final String? fromDatetime;

  @JsonKey(name: 'to_datetime')
  final String? toDatetime;

  @JsonKey(name: 'shutdown_from_datetime')
  final String? shutdownFromDatetime;

  @JsonKey(name: 'shutdown_to_datetime')
  final String? shutdownToDatetime;

  final String? note;

  @JsonKey(name: 'court_end_date')
  final String? courtEndDate;

  @JsonKey(name: 'is_activated')
  final int? isActivated;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'general_slots')
  final List<BookingSlotModel>? generalSlots;

  @JsonKey(name: 'privilege_slots')
  final List<BookingSlotModel>? privilegeSlots;

  final List<ScheduleSlotModel>? slots;

  CourtModel({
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
    this.fromDatetime,
    this.toDatetime,
    this.shutdownFromDatetime,
    this.shutdownToDatetime,
    this.note,
    this.courtEndDate,
    this.isActivated,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.generalSlots,
    this.privilegeSlots,
    this.slots,
  });

  factory CourtModel.fromJson(Map<String, dynamic> json) =>
      _$CourtModelFromJson(json);

  Map<String, dynamic> toJson() => _$CourtModelToJson(this);
}

@JsonSerializable()
class BookingSlotModel {
  final String? slot;
  final int? status;

  @JsonKey(name: 'status_text')
  final String? statusText;

  @JsonKey(name: 'color_code')
  final String? colorCode;

  final num? price;
  final num? discount;
  final num? originalDiscount;

  @JsonKey(name: 'discounted_price')
  final num? discountedPrice;

  final List<CoachModel>? coaches;

  BookingSlotModel({
    this.slot,
    this.status,
    this.statusText,
    this.colorCode,
    this.price,
    this.discount,
    this.originalDiscount,
    this.discountedPrice,
    this.coaches,
  });

  bool get isAvailableSlot =>
      (status == 0) ||
      (statusText != null && statusText!.trim().toLowerCase() == 'available');

  bool get isWaitlistedSlot =>
      (status == 1) ||
      (statusText != null && statusText!.trim().toLowerCase().contains('wait'));

  bool get isNotAvailableSlot => !isAvailableSlot && !isWaitlistedSlot;

  factory BookingSlotModel.fromJson(Map<String, dynamic> json) =>
      _$BookingSlotModelFromJson(json);

  Map<String, dynamic> toJson() => _$BookingSlotModelToJson(this);
}

@JsonSerializable()
class CoachModel {
  @JsonKey(name: 'coach_id')
  final int? coachId;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'coach_name')
  final String? coachName;

  @JsonKey(name: 'coach_image')
  final String? coachImage;

  @JsonKey(name: 'hourly_session_rate')
  final String? hourlySessionRate;

  @JsonKey(name: '30mins_session_rate')
  final num? thirtyMinsSessionRate;

  final String? currency;

  @JsonKey(name: 'service_days')
  final List<String>? serviceDays;

  @JsonKey(name: 'service_start_time')
  final String? serviceStartTime;

  @JsonKey(name: 'service_end_time')
  final String? serviceEndTime;

  CoachModel({
    this.coachId,
    this.userId,
    this.coachName,
    this.coachImage,
    this.hourlySessionRate,
    this.thirtyMinsSessionRate,
    this.currency,
    this.serviceDays,
    this.serviceStartTime,
    this.serviceEndTime,
  });

  factory CoachModel.fromJson(Map<String, dynamic> json) =>
      _$CoachModelFromJson(json);

  Map<String, dynamic> toJson() => _$CoachModelToJson(this);
}

@JsonSerializable()
class ScheduleSlotModel {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'schedule_id')
  final int? scheduleId;

  @JsonKey(name: 'schedule_court_id')
  final int? scheduleCourtId;

  @JsonKey(name: 'slot_start_date')
  final String? slotStartDate;

  @JsonKey(name: 'slot_end_date')
  final String? slotEndDate;

  @JsonKey(name: 'schedule_day')
  final String? scheduleDay;

  @JsonKey(name: 'start_time')
  final String? startTime;

  @JsonKey(name: 'end_time')
  final String? endTime;

  @JsonKey(name: 'is_privilege_slot')
  final int? isPrivilegeSlot;

  @JsonKey(name: 'privilege_start_time')
  final String? privilegeStartTime;

  @JsonKey(name: 'privilege_end_time')
  final String? privilegeEndTime;

  @JsonKey(name: 'is_activated')
  final int? isActivated;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  ScheduleSlotModel({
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

  factory ScheduleSlotModel.fromJson(Map<String, dynamic> json) =>
      _$ScheduleSlotModelFromJson(json);

  Map<String, dynamic> toJson() => _$ScheduleSlotModelToJson(this);
}

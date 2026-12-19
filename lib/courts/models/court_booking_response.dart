import 'package:json_annotation/json_annotation.dart';

part 'court_booking_response.g.dart';

@JsonSerializable(explicitToJson: true)
class CourtBookingResponse {
  final bool success;
  final String? message;

  @JsonKey(name: 'schedules')
  final CourtBookingData? schedules;

  CourtBookingResponse({
    required this.success,
    this.message,
    this.schedules,
  });

  factory CourtBookingResponse.fromJson(Map<String, dynamic> json) =>
      _$CourtBookingResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CourtBookingResponseToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CourtBookingData {
  @JsonKey(name: 'branch_id', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? branchId;

  @JsonKey(name: 'branch_avg_rating')
  final num? branchAvgRating;

  @JsonKey(name: 'sport_id', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? sportId;

  @JsonKey(name: 'schedules', defaultValue: [])
  final List<CourtSchedule> courts;

  @JsonKey(name: 'block_coaches', defaultValue: [])
  final List<dynamic> blockCoaches;

  final Billing? billing;

  @JsonKey(name: 'my_offer', defaultValue: [])
  final List<MyOffer> myOffer;

  CourtBookingData({
    this.branchId,
    this.branchAvgRating,
    this.sportId,
    this.courts = const [],
    this.blockCoaches = const [],
    this.billing,
    this.myOffer = const [],
  });

  factory CourtBookingData.fromJson(Map<String, dynamic> json) =>
      _$CourtBookingDataFromJson(json);

  Map<String, dynamic> toJson() => _$CourtBookingDataToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CourtSchedule {
  @JsonKey(name: 'court_id', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? id;

  @JsonKey(name: 'court_no', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? courtNo;

  @JsonKey(name: 'is_deleted', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? isDeleted;

  @JsonKey(name: 'court_image')
  final String? courtImg;

  @JsonKey(name: 'sports_type')
  final String? sportsType;

  @JsonKey(fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? discount;

  @JsonKey(name: 'break_after_each_booking', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? breakAfterEachBooking;

  @JsonKey(name: 'max_players', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? maxPlayers;

  @JsonKey(name: 'max_teams', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? maxTeams;

  @JsonKey(name: 'status')
  final String? scheduleStatus;

  @JsonKey(name: 'court_end_date')
  final String? courtEndDate;

  @JsonKey(name: 'slot_details', defaultValue: [])
  final List<CourtSlotGroup> slotDetails;

  @JsonKey(name: 'schedule_type')
  final String? scheduleType;

  @JsonKey(name: 'from_datetime')
  final String? fromDatetime;

  @JsonKey(name: 'to_datetime')
  final String? toDatetime;

  final String? note;

  CourtSchedule({
    this.id,
    this.courtNo,
    this.isDeleted,
    this.courtImg,
    this.sportsType,
    this.discount,
    this.breakAfterEachBooking,
    this.maxPlayers,
    this.maxTeams,
    this.scheduleStatus,
    this.courtEndDate,
    this.slotDetails = const [],
    this.scheduleType,
    this.fromDatetime,
    this.toDatetime,
    this.note,
  });

  factory CourtSchedule.fromJson(Map<String, dynamic> json) =>
      _$CourtScheduleFromJson(json);

  Map<String, dynamic> toJson() => _$CourtScheduleToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CourtSlotGroup {
  @JsonKey(name: 'slot_start_date')
  final String? slotStartDate;

  @JsonKey(name: 'slot_end_date')
  final String? slotEndDate;

  @JsonKey(defaultValue: [])
  final List<CourtSlot> slots;

  CourtSlotGroup({this.slotStartDate, this.slotEndDate, this.slots = const []});

  factory CourtSlotGroup.fromJson(Map<String, dynamic> json) =>
      _$CourtSlotGroupFromJson(json);

  Map<String, dynamic> toJson() => _$CourtSlotGroupToJson(this);
}

@JsonSerializable()
class CourtSlot {
  @JsonKey(fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? id;

  @JsonKey(name: 'schedule_day')
  final String? scheduleDay;

  @JsonKey(name: 'start_time')
  final String? startTime;

  @JsonKey(name: 'end_time')
  final String? endTime;

  @JsonKey(name: 'is_privilege_slot', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? isPrivilegeSlot;

  @JsonKey(name: 'pre_start_time')
  final String? privilegeStartTime;

  @JsonKey(name: 'pre_end_time')
  final String? privilegeEndTime;

  CourtSlot({
    this.id,
    this.scheduleDay,
    this.startTime,
    this.endTime,
    this.isPrivilegeSlot,
    this.privilegeStartTime,
    this.privilegeEndTime,
  });

  factory CourtSlot.fromJson(Map<String, dynamic> json) =>
      _$CourtSlotFromJson(json);

  Map<String, dynamic> toJson() => _$CourtSlotToJson(this);
}

@JsonSerializable(explicitToJson: true)
class Billing {
  @JsonKey(name: 'billing_meter', defaultValue: [])
  final List<BillingMeter> billingMeter;

  @JsonKey(name: 'guest_seating')
  final String? guestSeating;

  final String? capacity;

  Billing({this.billingMeter = const [], this.guestSeating, this.capacity});

  factory Billing.fromJson(Map<String, dynamic> json) =>
      _$BillingFromJson(json);

  Map<String, dynamic> toJson() => _$BillingToJson(this);
}

@JsonSerializable()
class BillingMeter {
  @JsonKey(name: 'billing_meter', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? billingMeter;

  @JsonKey(name: 'billing_type')
  final String? billingType;

  @JsonKey(fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? charges;

  BillingMeter({this.billingMeter, this.billingType, this.charges});

  factory BillingMeter.fromJson(Map<String, dynamic> json) =>
      _$BillingMeterFromJson(json);

  Map<String, dynamic> toJson() => _$BillingMeterToJson(this);
}

@JsonSerializable()
class MyOffer {
  final String? type;

  @JsonKey(name: 'applicable_to_role')
  final String? applicableToRole;

  final String? inclusions;
  final String? currency;

  @JsonKey(name: 'per_booking_amt', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? perBookingAmt;

  @JsonKey(name: 'per_day_amt', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? perDayAmt;

  @JsonKey(name: 'per_week_amt', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? perWeekAmt;

  @JsonKey(name: 'per_month_amt', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? perMonthAmt;

  @JsonKey(name: 'per_year_amt', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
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

int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

dynamic _toIntOrNullToJson(int? value) => value;


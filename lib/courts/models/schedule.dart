import 'package:json_annotation/json_annotation.dart';

import 'court.dart';

part 'schedule.g.dart';

@JsonSerializable(explicitToJson: true)
class Schedule {
  @JsonKey(fromJson: _toInt, toJson: _toIntToJson)
  final int id;

  @JsonKey(name: 'user_id', fromJson: _toInt, toJson: _toIntToJson)
  final int userId;

  final String role;

  @JsonKey(name: 'branch_id', fromJson: _toInt, toJson: _toIntToJson)
  final int branchId;

  @JsonKey(name: 'sport_id', fromJson: _toInt, toJson: _toIntToJson)
  final int sportId;

  @JsonKey(name: 'billing_method_option1_id', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? billingMethodOption1Id;

  @JsonKey(name: 'billing_method_option1_value', fromJson: _toNumOrNull, toJson: _toNumOrNullToJson)
  final num? billingMethodOption1Value;

  @JsonKey(name: 'billing_method_option2_id', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? billingMethodOption2Id;

  @JsonKey(name: 'billing_method_option2_value', fromJson: _toNumOrNull, toJson: _toNumOrNullToJson)
  final num? billingMethodOption2Value;

  @JsonKey(name: 'billing_method_option3_id', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? billingMethodOption3Id;

  @JsonKey(name: 'billing_method_option3_value', fromJson: _toNumOrNull, toJson: _toNumOrNullToJson)
  final num? billingMethodOption3Value;

  @JsonKey(name: 'billing_method_option4_id', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? billingMethodOption4Id;

  @JsonKey(name: 'billing_method_option4_value', fromJson: _toNumOrNull, toJson: _toNumOrNullToJson)
  final num? billingMethodOption4Value;

  @JsonKey(name: 'billing_method_option5_id', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? billingMethodOption5Id;

  @JsonKey(name: 'billing_method_option5_value', fromJson: _toNumOrNull, toJson: _toNumOrNullToJson)
  final num? billingMethodOption5Value;

  @JsonKey(name: 'guest_seating')
  final String guestSeating;

  final String capacity;

  @JsonKey(name: 'is_activated', fromJson: _toInt, toJson: _toIntToJson)
  final int isActivated;

  @JsonKey(name: 'is_deleted', fromJson: _toInt, toJson: _toIntToJson)
  final int isDeleted;

  @JsonKey(defaultValue: [])
  final List<Court> courts;

  @JsonKey(defaultValue: [])
  final List<Offer> offers;

  Schedule({
    required this.id,
    required this.userId,
    required this.role,
    required this.branchId,
    required this.sportId,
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
    required this.guestSeating,
    required this.capacity,
    required this.isActivated,
    required this.isDeleted,
    required this.courts,
    required this.offers,
  });

  factory Schedule.fromJson(Map<String, dynamic> json) => _$ScheduleFromJson(json);

  Map<String, dynamic> toJson() => _$ScheduleToJson(this);
}

@JsonSerializable()
class Offer {
  @JsonKey(fromJson: _toInt, toJson: _toIntToJson)
  final int id;

  @JsonKey(name: 'user_id', fromJson: _toInt, toJson: _toIntToJson)
  final int userId;

  final String role;

  @JsonKey(name: 'schedule_id', fromJson: _toInt, toJson: _toIntToJson)
  final int scheduleId;

  final String type;

  @JsonKey(name: 'applicable_to_role')
  final String applicableToRole;

  final String inclusions;
  final String? currency;

  @JsonKey(name: 'per_booking_amt', fromJson: _toNum, toJson: _toNumToJson)
  final num perBookingAmt;

  @JsonKey(name: 'per_day_amt', fromJson: _toNum, toJson: _toNumToJson)
  final num perDayAmt;

  @JsonKey(name: 'per_week_amt', fromJson: _toNum, toJson: _toNumToJson)
  final num perWeekAmt;

  @JsonKey(name: 'per_month_amt', fromJson: _toNum, toJson: _toNumToJson)
  final num perMonthAmt;

  @JsonKey(name: 'per_year_amt', fromJson: _toNum, toJson: _toNumToJson)
  final num perYearAmt;

  @JsonKey(name: 'is_deleted', fromJson: _toInt, toJson: _toIntToJson)
  final int isDeleted;

  Offer({
    required this.id,
    required this.userId,
    required this.role,
    required this.scheduleId,
    required this.type,
    required this.applicableToRole,
    required this.inclusions,
    this.currency,
    required this.perBookingAmt,
    required this.perDayAmt,
    required this.perWeekAmt,
    required this.perMonthAmt,
    required this.perYearAmt,
    required this.isDeleted,
  });

  factory Offer.fromJson(Map<String, dynamic> json) => _$OfferFromJson(json);

  Map<String, dynamic> toJson() => _$OfferToJson(this);
}

int _toInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

dynamic _toIntToJson(int value) => value;

int? _toIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

dynamic _toIntOrNullToJson(int? value) => value;

num _toNum(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value;
  if (value is String) return num.tryParse(value) ?? 0;
  return 0;
}

dynamic _toNumToJson(num value) => value;

num? _toNumOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

dynamic _toNumOrNullToJson(num? value) => value;


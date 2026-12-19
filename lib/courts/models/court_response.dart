import 'package:json_annotation/json_annotation.dart';

part 'court_response.g.dart';

@JsonSerializable(explicitToJson: true)
class ClubCourtResponse1 {
  final bool success;
  final String message;

  @JsonKey(name: 'schedules')
  final CourtScheduleMeta schedules;

  ClubCourtResponse1({
    required this.success,
    required this.message,
    required this.schedules,
  });

  factory ClubCourtResponse1.fromJson(Map<String, dynamic> json) =>
      _$ClubCourtResponse1FromJson(json);

  Map<String, dynamic> toJson() => _$ClubCourtResponse1ToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CourtScheduleMeta {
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

  CourtScheduleMeta({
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
  });

  factory CourtScheduleMeta.fromJson(Map<String, dynamic> json) =>
      _$CourtScheduleMetaFromJson(json);

  Map<String, dynamic> toJson() => _$CourtScheduleMetaToJson(this);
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


num? _toNumOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  return null;
}

dynamic _toNumOrNullToJson(num? value) => value;

import 'package:json_annotation/json_annotation.dart';

import 'schedule.dart';

part 'sport.g.dart';

@JsonSerializable(explicitToJson: true)
class SportCourtResponse {
  @JsonKey(name: 'sport_id', fromJson: _toInt, toJson: _toIntToJson)
  final int sportId;

  @JsonKey(name: 'sport_name')
  final String sportName;

  @JsonKey(defaultValue: [])
  final List<CourtUtilization> utilization;

  @JsonKey(name: 'courts', fromJson: _courtsFromJson, toJson: _courtsToJson)
  final List<Schedule> courts;

  SportCourtResponse({
    required this.sportId,
    required this.sportName,
    required this.utilization,
    required this.courts,
  });

  factory SportCourtResponse.fromJson(Map<String, dynamic> json) =>
      _$SportCourtResponseFromJson(json);

  Map<String, dynamic> toJson() => _$SportCourtResponseToJson(this);
}

List<Schedule> _courtsFromJson(dynamic value) {
  if (value is List) {
    return value.whereType<Map<String, dynamic>>().map(Schedule.fromJson).toList();
  }

  if (value is Map<String, dynamic>) {
    final data = value['data'];

    if (data is List) {
      return data.whereType<Map<String, dynamic>>().map(Schedule.fromJson).toList();
    }
  }

  return [];
}

dynamic _courtsToJson(List<Schedule> courts) {
  return courts.map((e) => e.toJson()).toList();
}

@JsonSerializable()
class CourtUtilization {
  @JsonKey(name: 'court_name')
  final String courtName;

  @JsonKey(name: 'court_id', fromJson: _toIntOrNull, toJson: _toIntOrNullToJson)
  final int? courtId;

  @JsonKey(name: 'per_day')
  final num perDay;

  @JsonKey(name: 'per_week')
  final num perWeek;

  @JsonKey(name: 'per_month')
  final num perMonth;

  @JsonKey(name: 'color_code')
  final String? colorCode;

  @JsonKey(name: 'text_color')
  final String? textColor;

  @JsonKey(name: 'utilization_status')
  final String? utilizationStatus;

  CourtUtilization({
    required this.courtName,
    this.courtId,
    required this.perDay,
    required this.perWeek,
    required this.perMonth,
    this.colorCode,
    this.textColor,
    this.utilizationStatus,
  });

  factory CourtUtilization.fromJson(Map<String, dynamic> json) =>
      _$CourtUtilizationFromJson(json);

  Map<String, dynamic> toJson() => _$CourtUtilizationToJson(this);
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

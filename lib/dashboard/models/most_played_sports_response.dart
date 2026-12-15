import 'package:json_annotation/json_annotation.dart';

part 'most_played_sports_response.g.dart';

@JsonSerializable()
class MostPlayedSportsResponse {
  final bool status;
  final String? year;
  @JsonKey(name: 'overall_played_sports_percentage')
  final double? overallPlayedSportsPercentage;
  @JsonKey(name: 'average_played_sports_percentage')
  final double? averagePlayedSportsPercentage;
  final List<SportData> data;
  @JsonKey(name: 'previousYear')
  final int? previousYear;
  @JsonKey(name: 'nextYear')
  final int? nextYear;

  MostPlayedSportsResponse({
    required this.status,
    this.year,
    this.overallPlayedSportsPercentage,
    this.averagePlayedSportsPercentage,
    this.data = const [],
    this.previousYear,
    this.nextYear,
  });

  factory MostPlayedSportsResponse.fromJson(Map<String, dynamic> json) => 
      _$MostPlayedSportsResponseFromJson(json);

  Map<String, dynamic> toJson() => _$MostPlayedSportsResponseToJson(this);
}

@JsonSerializable()
class SportData {
  @JsonKey(name: 'sport_id')
  final int sportId;
  @JsonKey(name: 'sport_name')
  final String sportName;
  @JsonKey(name: 'total_bookings')
  final int totalBookings;
  final double percentage;

  SportData({
    required this.sportId,
    required this.sportName,
    required this.totalBookings,
    required this.percentage,
  });

  factory SportData.fromJson(Map<String, dynamic> json) => 
      _$SportDataFromJson(json);

  Map<String, dynamic> toJson() => _$SportDataToJson(this);
}

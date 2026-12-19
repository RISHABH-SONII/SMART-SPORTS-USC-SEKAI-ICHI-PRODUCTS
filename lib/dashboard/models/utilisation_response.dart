import 'package:json_annotation/json_annotation.dart';

part 'utilisation_response.g.dart';

@JsonSerializable()
class UtilisationResponse {
  final bool status;
  @JsonKey(name: 'filter_by_courts')
  final String? filterByCourts;
  @JsonKey(name: 'filter_by_coach')
  final String? filterByCoach;
  @JsonKey(name: 'court_utilisation')
  final UtilisationData? courtUtilisation;
  @JsonKey(name: 'coach_utilisation')
  final UtilisationData? coachUtilisation;

  UtilisationResponse({
    required this.status,
    this.filterByCourts,
    this.filterByCoach,
    this.courtUtilisation,
    this.coachUtilisation,
  });

  factory UtilisationResponse.fromJson(Map<String, dynamic> json) => _$UtilisationResponseFromJson(json);
  Map<String, dynamic> toJson() => _$UtilisationResponseToJson(this);
}

@JsonSerializable()
class UtilisationData {
  @JsonKey(name: 'average_utilisation')
  final double? averageUtilisation;
  final List<UtilisationGraphData> graph;

  UtilisationData({
    this.averageUtilisation,
    this.graph = const [],
  });

  factory UtilisationData.fromJson(Map<String, dynamic> json) => _$UtilisationDataFromJson(json);
  Map<String, dynamic> toJson() => _$UtilisationDataToJson(this);
}

@JsonSerializable()
class UtilisationGraphData {
  final String date;
  final double percentage;

  UtilisationGraphData({
    required this.date,
    required this.percentage,
  });

  factory UtilisationGraphData.fromJson(Map<String, dynamic> json) => _$UtilisationGraphDataFromJson(json);
  Map<String, dynamic> toJson() => _$UtilisationGraphDataToJson(this);
}

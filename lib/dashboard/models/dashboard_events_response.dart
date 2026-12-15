import 'package:json_annotation/json_annotation.dart';

part 'dashboard_events_response.g.dart';

@JsonSerializable()
class DashboardEventsResponse {
  final bool success;
  final DashboardEventsData? data;

  DashboardEventsResponse({
    required this.success,
    this.data,
  });

  factory DashboardEventsResponse.fromJson(Map<String, dynamic> json) => 
      _$DashboardEventsResponseFromJson(json);

  Map<String, dynamic> toJson() => _$DashboardEventsResponseToJson(this);
}

@JsonSerializable()
class DashboardEventsData {
  @JsonKey(name: 'total_events')
  final int totalEvents;
  @JsonKey(name: 'selected_countries')
  final List<String> selectedCountries;
  final List<EventGraphData> graph;

  DashboardEventsData({
    required this.totalEvents,
    required this.selectedCountries,
    required this.graph,
  });

  factory DashboardEventsData.fromJson(Map<String, dynamic> json) => 
      _$DashboardEventsDataFromJson(json);

  Map<String, dynamic> toJson() => _$DashboardEventsDataToJson(this);
}

@JsonSerializable()
class EventGraphData {
  final String country;
  @JsonKey(name: 'total_events')
  final int totalEvents;

  EventGraphData({
    required this.country,
    required this.totalEvents,
  });

  factory EventGraphData.fromJson(Map<String, dynamic> json) => 
      _$EventGraphDataFromJson(json);

  Map<String, dynamic> toJson() => _$EventGraphDataToJson(this);
}

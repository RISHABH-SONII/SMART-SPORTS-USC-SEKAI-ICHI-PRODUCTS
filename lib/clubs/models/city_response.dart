import 'package:json_annotation/json_annotation.dart';

part 'city_response.g.dart';

@JsonSerializable()
class CityResponse {
  final bool success;
  @JsonKey(name: 'search_name')
  final String? searchName;
  final String message;
  final List<CityItem> data;

  CityResponse({
    required this.success,
    this.searchName,
    required this.message,
    required this.data,
  });

  factory CityResponse.fromJson(Map<String, dynamic> json) =>
      _$CityResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CityResponseToJson(this);
}

@JsonSerializable()
class CityItem {
  final int id;
  final String name;
  @JsonKey(name: 'state_id')
  final int? stateId;
  @JsonKey(name: 'city_short_name')
  final String? cityShortName;
  final int status;

  CityItem({
    required this.id,
    required this.name,
    this.stateId,
    this.cityShortName,
    required this.status,
  });

  factory CityItem.fromJson(Map<String, dynamic> json) =>
      _$CityItemFromJson(json);

  Map<String, dynamic> toJson() => _$CityItemToJson(this);
}

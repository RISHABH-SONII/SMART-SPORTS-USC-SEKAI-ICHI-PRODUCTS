import 'package:json_annotation/json_annotation.dart';
import 'package:smart_sports/courts/models/main_club.dart';

import 'branch.dart';

part 'club_courts_response.g.dart';

@JsonSerializable(explicitToJson: true)
class ClubCourtsResponse {
  final bool success;
  final String message;

  @JsonKey(name: 'main_club')
  final MainClub mainClub;

  @JsonKey(defaultValue: [])
  final List<Branch> data;

  ClubCourtsResponse({
    required this.success,
    required this.message,
    required this.mainClub,
    required this.data,
  });

  factory ClubCourtsResponse.fromJson(Map<String, dynamic> json) =>
      _$ClubCourtsResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ClubCourtsResponseToJson(this);
}

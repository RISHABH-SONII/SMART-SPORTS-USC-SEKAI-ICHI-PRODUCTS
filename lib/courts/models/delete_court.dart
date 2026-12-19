import 'package:json_annotation/json_annotation.dart';

part 'delete_court.g.dart';

@JsonSerializable()
class DeleteCourtResponse {
  final bool success;
  final String message;

  DeleteCourtResponse({
    required this.success,
    required this.message,
  });

  factory DeleteCourtResponse.fromJson(Map<String, dynamic> json) =>
      _$DeleteCourtResponseFromJson(json);

  Map<String, dynamic> toJson() => _$DeleteCourtResponseToJson(this);
}
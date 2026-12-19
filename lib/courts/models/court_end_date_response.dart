import 'package:json_annotation/json_annotation.dart';

part 'court_end_date_response.g.dart';

@JsonSerializable()
class CourtEndDateResponse {
  final bool success;

  @JsonKey(name: 'last_booking_date')
  final String? lastBookingDate;

  final String? message;

  CourtEndDateResponse({
    required this.success,
    this.lastBookingDate,
    this.message,
  });

  factory CourtEndDateResponse.fromJson(Map<String, dynamic> json) =>
      _$CourtEndDateResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CourtEndDateResponseToJson(this);
}
import 'package:json_annotation/json_annotation.dart';

part 'check_court_booking_response.g.dart';

@JsonSerializable(explicitToJson: true)
class CheckCourtBookingResponse {
  final bool success;
  final String? message;

  @JsonKey(defaultValue: [])
  final List<CheckCourtBookingData> data;

  final dynamic error;

  CheckCourtBookingResponse({
    required this.success,
    this.message,
    this.data = const [],
    this.error,
  });

  factory CheckCourtBookingResponse.fromJson(Map<String, dynamic> json) =>
      _$CheckCourtBookingResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CheckCourtBookingResponseToJson(this);
}

@JsonSerializable()
class CheckCourtBookingData {
  @JsonKey(name: 'court_id')
  final int? courtId;

  @JsonKey(name: 'last_booking_date')
  final String? lastBookingDate;

  final bool? updated;

  CheckCourtBookingData({
    this.courtId,
    this.lastBookingDate,
    this.updated,
  });

  factory CheckCourtBookingData.fromJson(Map<String, dynamic> json) =>
      _$CheckCourtBookingDataFromJson(json);

  Map<String, dynamic> toJson() => _$CheckCourtBookingDataToJson(this);
}
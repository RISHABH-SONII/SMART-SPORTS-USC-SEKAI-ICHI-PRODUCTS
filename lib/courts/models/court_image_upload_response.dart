import 'package:json_annotation/json_annotation.dart';

part 'court_image_upload_response.g.dart';

@JsonSerializable(explicitToJson: true)
class CourtImageUploadResponse {
  final bool success;
  final String message;

  @JsonKey(defaultValue: [])
  final List<CourtImageData> data;

  CourtImageUploadResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory CourtImageUploadResponse.fromJson(Map<String, dynamic> json) =>
      _$CourtImageUploadResponseFromJson(json);

  Map<String, dynamic> toJson() =>
      _$CourtImageUploadResponseToJson(this);
}

@JsonSerializable()
class CourtImageData {
  final int id;

  @JsonKey(name: 'user_id')
  final int userId;

  @JsonKey(name: 'schedule_id')
  final int scheduleId;

  @JsonKey(name: 'court_no')
  final int courtNo;

  @JsonKey(name: 'is_repeat_schedule_for_other_courts')
  final int isRepeatScheduleForOtherCourts;

  @JsonKey(name: 'is_schedule_same')
  final int isScheduleSame;

  @JsonKey(name: 'court_name')
  final String courtName;

  @JsonKey(name: 'court_img')
  final String? courtImg;

  @JsonKey(name: 'sports_type')
  final String sportsType;

  final int discount;

  @JsonKey(name: 'break_after_each_booking')
  final int breakAfterEachBooking;

  @JsonKey(name: 'max_players')
  final int maxPlayers;

  @JsonKey(name: 'max_teams')
  final int maxTeams;

  @JsonKey(name: 'schedule_status')
  final String scheduleStatus;

  @JsonKey(name: 'schedule_type')
  final String? scheduleType;

  @JsonKey(name: 'from_datetime')
  final String? fromDatetime;

  @JsonKey(name: 'to_datetime')
  final String? toDatetime;

  final String? note;

  @JsonKey(name: 'court_end_date')
  final String? courtEndDate;

  @JsonKey(name: 'is_activated')
  final int isActivated;

  @JsonKey(name: 'is_deleted')
  final int isDeleted;

  @JsonKey(name: 'created_at')
  final String createdAt;

  @JsonKey(name: 'updated_at')
  final String updatedAt;

  CourtImageData({
    required this.id,
    required this.userId,
    required this.scheduleId,
    required this.courtNo,
    required this.isRepeatScheduleForOtherCourts,
    required this.isScheduleSame,
    required this.courtName,
    this.courtImg,
    required this.sportsType,
    required this.discount,
    required this.breakAfterEachBooking,
    required this.maxPlayers,
    required this.maxTeams,
    required this.scheduleStatus,
    this.scheduleType,
    this.fromDatetime,
    this.toDatetime,
    this.note,
    this.courtEndDate,
    required this.isActivated,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CourtImageData.fromJson(Map<String, dynamic> json) =>
      _$CourtImageDataFromJson(json);

  Map<String, dynamic> toJson() =>
      _$CourtImageDataToJson(this);
}
import 'package:json_annotation/json_annotation.dart';

import 'slot.dart';

part 'court.g.dart';

@JsonSerializable(explicitToJson: true)
class Court {
  @JsonKey(fromJson: _toInt, toJson: _toIntToJson)
  final int id;

  @JsonKey(name: 'user_id', fromJson: _toInt, toJson: _toIntToJson)
  final int userId;

  @JsonKey(name: 'schedule_id', fromJson: _toInt, toJson: _toIntToJson)
  final int scheduleId;

  @JsonKey(name: 'court_no', fromJson: _toInt, toJson: _toIntToJson)
  final int courtNo;

  @JsonKey(name: 'is_repeat_schedule_for_other_courts', fromJson: _toInt, toJson: _toIntToJson)
  final int isRepeatScheduleForOtherCourts;

  @JsonKey(name: 'is_schedule_same', fromJson: _toInt, toJson: _toIntToJson)
  final int isScheduleSame;

  @JsonKey(name: 'court_name')
  final String courtName;

  @JsonKey(name: 'court_img')
  final String? courtImg;

  @JsonKey(name: 'court_img_url')
  final String courtImgUrl;

  @JsonKey(name: 'sports_type')
  final String sportsType;

  @JsonKey(fromJson: _toNum, toJson: _toNumToJson)
  final num discount;

  @JsonKey(name: 'break_after_each_booking', fromJson: _toInt, toJson: _toIntToJson)
  final int breakAfterEachBooking;

  @JsonKey(name: 'max_players', fromJson: _toInt, toJson: _toIntToJson)
  final int maxPlayers;

  @JsonKey(name: 'max_teams', fromJson: _toInt, toJson: _toIntToJson)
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

  @JsonKey(name: 'is_activated', fromJson: _toInt, toJson: _toIntToJson)
  final int isActivated;

  @JsonKey(name: 'is_deleted', fromJson: _toInt, toJson: _toIntToJson)
  final int isDeleted;

  @JsonKey(name: 'slots_details', defaultValue: [])
  final List<SlotDetail> slotsDetails;

  Court({
    required this.id,
    required this.userId,
    required this.scheduleId,
    required this.courtNo,
    required this.isRepeatScheduleForOtherCourts,
    required this.isScheduleSame,
    required this.courtName,
    this.courtImg,
    required this.courtImgUrl,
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
    required this.slotsDetails,
  });

  factory Court.fromJson(Map<String, dynamic> json) => _$CourtFromJson(json);

  Map<String, dynamic> toJson() => _$CourtToJson(this);
}

int _toInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

dynamic _toIntToJson(int value) => value;

num _toNum(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value;
  if (value is String) return num.tryParse(value) ?? 0;
  return 0;
}

dynamic _toNumToJson(num value) => value;


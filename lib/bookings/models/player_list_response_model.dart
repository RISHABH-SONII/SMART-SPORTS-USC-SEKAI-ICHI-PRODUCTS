import 'package:json_annotation/json_annotation.dart';

part 'player_list_response_model.g.dart';

@JsonSerializable()
class PlayerListResponseModel {
  bool? success;
  PlayerListData? data;

  PlayerListResponseModel({this.success, this.data});

  factory PlayerListResponseModel.fromJson(Map<String, dynamic> json) =>
      _$PlayerListResponseModelFromJson(json);

  Map<String, dynamic> toJson() => _$PlayerListResponseModelToJson(this);
}

@JsonSerializable()
class PlayerListData {
  @JsonKey(name: 'booking_id')
  int? bookingId;

  @JsonKey(name: 'branch_id')
  int? branchId;

  List<Player>? players;

  PlayerListData({this.bookingId, this.branchId, this.players});

  factory PlayerListData.fromJson(Map<String, dynamic> json) =>
      _$PlayerListDataFromJson(json);

  Map<String, dynamic> toJson() => _$PlayerListDataToJson(this);
}

@JsonSerializable()
class Player {
  @JsonKey(name: 'user_id')
  int? userId;

  String? firstname;
  String? lastname;
  String? email;

  @JsonKey(name: 'avatar_url')
  String? avatarUrl;

  String? status;
  int? age;

  @JsonKey(name: 'primary_sport')
  String? primarySport;

  @JsonKey(name: 'club_affiliation')
  String? clubAffiliation;

  @JsonKey(name: 'skill_level')
  String? skillLevel;

  @JsonKey(name: 'player_stats')
  PlayerStats? playerStats;

  @JsonKey(name: 'location_distance')
  LocationDistance? locationDistance;

  String? availability;

  @JsonKey(name: 'attendance_participation')
  String? attendanceParticipation;

  @JsonKey(name: 'medical_notes')
  String? medicalNotes;

  @JsonKey(name: 'language_spoken')
  String? languageSpoken;

  Player({
    this.userId,
    this.firstname,
    this.lastname,
    this.email,
    this.avatarUrl,
    this.status,
    this.age,
    this.primarySport,
    this.clubAffiliation,
    this.skillLevel,
    this.playerStats,
    this.locationDistance,
    this.availability,
    this.attendanceParticipation,
    this.medicalNotes,
    this.languageSpoken,
  });

  factory Player.fromJson(Map<String, dynamic> json) => _$PlayerFromJson(json);

  Map<String, dynamic> toJson() => _$PlayerToJson(this);
}

@JsonSerializable()
class PlayerStats {
  @JsonKey(name: 'matches_played')
  int? matchesPlayed;

  int? goals;
  int? assists;

  PlayerStats({this.matchesPlayed, this.goals, this.assists});

  factory PlayerStats.fromJson(Map<String, dynamic> json) => _$PlayerStatsFromJson(json);

  Map<String, dynamic> toJson() => _$PlayerStatsToJson(this);
}

@JsonSerializable()
class LocationDistance {
  String? location;
  String? distance;

  LocationDistance({this.location, this.distance});

  factory LocationDistance.fromJson(Map<String, dynamic> json) =>
      _$LocationDistanceFromJson(json);

  Map<String, dynamic> toJson() => _$LocationDistanceToJson(this);
}

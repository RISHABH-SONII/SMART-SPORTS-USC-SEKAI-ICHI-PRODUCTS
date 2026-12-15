import 'package:json_annotation/json_annotation.dart';

part 'branch_sports_response.g.dart';

double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}

String _safeString(dynamic value) {
  if (value == null) return '';
  return value.toString();
}

@JsonSerializable(explicitToJson: true)
class BranchSportsResponse {
  final bool success;
  final String message;

  @JsonKey(defaultValue: [])
  final List<BranchSportsData> data;

  BranchSportsResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory BranchSportsResponse.fromJson(Map<String, dynamic> json) =>
      _$BranchSportsResponseFromJson(json);

  Map<String, dynamic> toJson() => _$BranchSportsResponseToJson(this);
}

@JsonSerializable(explicitToJson: true)
class BranchSportsData {
  @JsonKey(name: 'branch_id')
  final int branchId;

  @JsonKey(name: 'branch_name', fromJson: _safeString)
  final String branchName;

  @JsonKey(name: 'avg_rating', fromJson: _toDouble, defaultValue: 0.0)
  final double avgRating;

  @JsonKey(defaultValue: [])
  final List<SportSimple> sports;

  BranchSportsData({
    required this.branchId,
    required this.branchName,
    required this.avgRating,
    required this.sports,
  });

  factory BranchSportsData.fromJson(Map<String, dynamic> json) =>
      _$BranchSportsDataFromJson(json);

  Map<String, dynamic> toJson() => _$BranchSportsDataToJson(this);
}

@JsonSerializable(explicitToJson: true)
class SportSimple {
  @JsonKey(name: 'sport_id')
  final int sportId;

  @JsonKey(name: 'sport_name')
  final String sportName;

  @JsonKey(defaultValue: [])
  final List<CoachSimple> coaches;

  SportSimple({
    required this.sportId,
    required this.sportName,
    required this.coaches,
  });

  factory SportSimple.fromJson(Map<String, dynamic> json) =>
      _$SportSimpleFromJson(json);

  Map<String, dynamic> toJson() => _$SportSimpleToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CoachSimple {
  @JsonKey(name: 'user_id')
  final int userId;

  final String firstname;
  final String lastname;

  @JsonKey(name: 'company_logo')
  final String? companyLogo;

  @JsonKey(name: 'coach_id')
  final int coachId;

  @JsonKey(name: 'exp_level_name')
  final String? expLevelName;

  @JsonKey(name: 'certi_filename')
  final String? certiFilename;

  @JsonKey(name: 'certificate_url')
  final String? certificateUrl;

  @JsonKey(name: 'certi_filename_url')
  final String? certiFilenameUrl;

  @JsonKey(name: 'company_logo_url')
  final String? companyLogoUrl;

  @JsonKey(name: 'all_sports', defaultValue: [])
  final List<String> allSports;

  @JsonKey(defaultValue: [])
  final List<CoachAvailability> availability;

  @JsonKey(name: 'is_block', defaultValue: false)
  final bool isBlock;

  CoachSimple({
    required this.userId,
    required this.firstname,
    required this.lastname,
    this.companyLogo,
    required this.coachId,
    this.expLevelName,
    this.certiFilename,
    this.certificateUrl,
    this.certiFilenameUrl,
    this.companyLogoUrl,
    required this.allSports,
    required this.availability,
    required this.isBlock,
  });

  factory CoachSimple.fromJson(Map<String, dynamic> json) =>
      _$CoachSimpleFromJson(json);

  Map<String, dynamic> toJson() => _$CoachSimpleToJson(this);

  String get fullName => '$firstname $lastname'.trim();
}

@JsonSerializable()
class CoachAvailability {
  @JsonKey(name: 'service_days')
  final String serviceDays;

  @JsonKey(name: 'service_start_time')
  final String serviceStartTime;

  @JsonKey(name: 'service_end_time')
  final String serviceEndTime;

  CoachAvailability({
    required this.serviceDays,
    required this.serviceStartTime,
    required this.serviceEndTime,
  });

  factory CoachAvailability.fromJson(Map<String, dynamic> json) =>
      _$CoachAvailabilityFromJson(json);

  Map<String, dynamic> toJson() => _$CoachAvailabilityToJson(this);
}
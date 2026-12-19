import 'package:json_annotation/json_annotation.dart';
import 'package:smart_sports/courts/models/rating_summary.dart';

import '../../clubs/models/club_address.dart';
import '../../common/models/club_item.dart';
import 'branch.dart';
import 'embedded_review.dart';

part 'main_club.g.dart';

@JsonSerializable(explicitToJson: true)
class MainClub {
  @JsonKey(name: 'club_id', fromJson: _toInt, toJson: _toIntToJson)
  final int clubId;

  @JsonKey(name: 'club_name')
  final String clubName;

  @JsonKey(name: 'club_logo')
  final String? clubLogo;

  @JsonKey(name: 'club_logo_url')
  final String? clubLogoUrl;

  @JsonKey(name: 'club_address')
  final ClubAddress? clubAddress;

  @JsonKey(name: 'club_sports', defaultValue: [])
  final List<String> clubSports;

  @JsonKey(
    name: 'total_branches',
    fromJson: _toInt,
    toJson: _toIntToJson,
    defaultValue: 0,
  )
  final int totalBranches;

  @JsonKey(name: 'total_courts', fromJson: _toInt, toJson: _toIntToJson, defaultValue: 0)
  final int totalCourts;

  /// API currently gives [].
  /// Keep dynamic to avoid parsing crash if backend changes structure later.
  @JsonKey(name: 'coaches_by_sport', defaultValue: [])
  final List<dynamic> coachesBySport;

  // Newly added
  @JsonKey(name: 'player_list')
  final List<ClubPlayer> playerList;

  @JsonKey(fromJson: _toDouble, defaultValue: 0.0)
  final double rating;

  @JsonKey(name: 'avg_rating', fromJson: _toDouble, defaultValue: 0.0)
  final double avgRating;

  @JsonKey(name: 'total_reviews', defaultValue: 0)
  final int totalReviews;

  // Newly added
  @JsonKey(name: 'rating_summary')
  final RatingSummary? ratingSummary;

  @JsonKey(name: 'reviews', defaultValue: [])
  final List<EmbeddedReview> reviews;

  @JsonKey(name: 'share_url')
  final String? shareUrl;

  const MainClub({
    required this.clubId,
    required this.clubName,
    this.clubLogo,
    this.clubLogoUrl,
    this.clubAddress,
    required this.clubSports,
    required this.totalBranches,
    required this.totalCourts,
    required this.coachesBySport,
    this.playerList = const [],
    required this.rating,
    required this.avgRating,
    required this.totalReviews,
    this.ratingSummary,
    required this.reviews,
    this.shareUrl,
  });

  factory MainClub.fromJson(Map<String, dynamic> json) => _$MainClubFromJson(json);

  Map<String, dynamic> toJson() => _$MainClubToJson(this);

  String get displayLogoUrl {
    final url = clubLogoUrl?.trim() ?? '';
    return url;
  }

  bool get hasLogo => displayLogoUrl.isNotEmpty;

  double get displayRating {
    if (avgRating > 0) return avgRating;
    return rating;
  }

  String get sportsText {
    if (clubSports.isEmpty) return 'No sports available';
    return clubSports.join(', ');
  }

  ClubItem toClubItem({List<Branch> branches = const []}) {
    final List<ClubCoachItem> coachDetailsList = [];
    final List<String> coachImages = [];
    final Set<String> seenNames = {};
    final Set<int> seenIds = {};

    void addCoachFromMap(dynamic item) {
      if (item is! Map) return;
      final map = Map<String, dynamic>.from(item);

      final rawName = map['name']?.toString() ?? map['coach_name']?.toString() ?? '';
      final cleanName = rawName.trim();
      final nameLower = cleanName.toLowerCase();
      if (cleanName.isEmpty || cleanName == '-') return;

      final rawUserId = map['user_id'] ?? map['coach_id'];
      final rawCoachUserId = map['coach_user_id'];

      final int userId = rawUserId is int
          ? rawUserId
          : int.tryParse(rawUserId?.toString() ?? '') ?? 0;

      final int coachUserId = rawCoachUserId is int
          ? rawCoachUserId
          : int.tryParse(rawCoachUserId?.toString() ?? '') ?? 0;

      // Deduplicate by name and IDs
      if (seenNames.contains(nameLower)) return;
      if (userId != 0 && seenIds.contains(userId)) return;
      if (coachUserId != 0 && seenIds.contains(coachUserId)) return;

      if (userId != 0) seenIds.add(userId);
      if (coachUserId != 0) seenIds.add(coachUserId);
      seenNames.add(nameLower);

      final sport = map['sport']?.toString() ?? map['sport_type']?.toString() ?? '';

      final rawImg =
          map['company_image_url']?.toString() ??
          map['company_logo_url']?.toString() ??
          map['company_logo']?.toString() ??
          map['img_url']?.toString() ??
          map['image_url']?.toString() ??
          map['avatar']?.toString() ??
          '';
      final formattedImg = formatImageUrl(rawImg);
      if (formattedImg.isNotEmpty) {
        coachImages.add(formattedImg);
      }

      final rateVal = map['hourly_session_rate']?.toString();
      final curr = map['currency']?.toString();
      String? hourlyRate;
      if (rateVal != null && rateVal.isNotEmpty && rateVal != 'null') {
        hourlyRate = '${curr != null && curr.isNotEmpty ? curr : "\$"} $rateVal';
      }

      final distVal = map['distance']?.toString();
      final distUnit = map['distance_unit']?.toString() ?? 'KM';
      String? distance;
      if (distVal != null && distVal.isNotEmpty && distVal != 'null') {
        distance = '$distVal $distUnit';
      }

      final double coachRating = (map['avg_rating'] is num)
          ? (map['avg_rating'] as num).toDouble()
          : (map['rating'] is num)
          ? (map['rating'] as num).toDouble()
          : double.tryParse(
                  map['avg_rating']?.toString() ?? map['rating']?.toString() ?? '',
                ) ??
                0.0;

      final int coachReviews = (map['total_reviews'] is num)
          ? (map['total_reviews'] as num).toInt()
          : int.tryParse(map['total_reviews']?.toString() ?? '') ?? 0;

      coachDetailsList.add(
        ClubCoachItem(
          id: userId != 0 ? userId : coachUserId,
          coachUserId: coachUserId != 0 ? coachUserId : null,
          name: cleanName,
          sportType: sport,
          imageUrl: formattedImg,
          rating: coachRating,
          reviews: coachReviews,
          hourlyRate: hourlyRate,
          distance: distance,
          language: map['language_spoken']?.toString(),
          genderPrefer: map['gender_preference']?.toString(),
        ),
      );
    }

    // 1. Collect from mainClub.coachesBySport
    for (final c in coachesBySport) {
      addCoachFromMap(c);
    }

    // 2. Also collect from branches in response.data if passed
    for (final b in branches) {
      for (final c in b.coaches) {
        addCoachFromMap(c);
      }
    }

    return ClubItem(
      id: clubId,
      userId: 0,
      clubName: clubName,
      clubParentId: 0,
      noOfUsers: 0,
      sportsNames: clubSports,
      branches: totalBranches,
      noOfCoaches: coachDetailsList.length,
      noOfCourts: totalCourts,
      isDeleted: 0,
      isFavouriteRaw: 0,
      ratingValue: displayRating,
      totalReviews: totalReviews,
      coachImageUrls: coachImages,
      coachDetails: coachDetailsList,
      clubBranchImageUrl: displayLogoUrl,
      address: clubAddress,
      shareUrl: shareUrl,
    );
  }
}

@JsonSerializable(explicitToJson: true)
class ClubPlayer {
  @JsonKey(name: 'user_id', fromJson: _toInt)
  final int userId;

  @JsonKey(name: 'firstname', defaultValue: '')
  final String firstName;

  @JsonKey(name: 'lastname', defaultValue: '')
  final String lastName;

  @JsonKey(name: 'email')
  final String? email;

  @JsonKey(name: 'image_url')
  final String? imageUrl;

  @JsonKey(name: 'age', fromJson: _toNullableInt)
  final int? age;

  @JsonKey(name: 'primary_sport')
  final String? primarySport;

  @JsonKey(name: 'club_affiliation')
  final String? clubAffiliation;

  @JsonKey(name: 'skill_level')
  final String? skillLevel;

  @JsonKey(name: 'player_stats')
  final PlayerStats? playerStats;

  @JsonKey(name: 'location_distance')
  final PlayerLocationDistance? locationDistance;

  @JsonKey(name: 'availability')
  final String? availability;

  @JsonKey(name: 'medical_notes')
  final String? medicalNotes;

  @JsonKey(name: 'language_spoken', fromJson: _toNullableString)
  final String? languageSpoken;

  const ClubPlayer({
    required this.userId,
    required this.firstName,
    required this.lastName,
    this.email,
    this.imageUrl,
    this.age,
    this.primarySport,
    this.clubAffiliation,
    this.skillLevel,
    this.playerStats,
    this.locationDistance,
    this.availability,
    this.medicalNotes,
    this.languageSpoken,
  });

  factory ClubPlayer.fromJson(Map<String, dynamic> json) => _$ClubPlayerFromJson(json);

  Map<String, dynamic> toJson() => _$ClubPlayerToJson(this);

  String get fullName =>
      [firstName.trim(), lastName.trim()].where((name) => name.isNotEmpty).join(' ');

  String get displayImageUrl => imageUrl?.trim() ?? '';

  bool get hasImage => displayImageUrl.isNotEmpty;

  String get initials {
    final parts = fullName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return '';

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

@JsonSerializable()
class PlayerStats {
  @JsonKey(name: 'matches_played', fromJson: _toInt, defaultValue: 0)
  final int matchesPlayed;

  @JsonKey(name: 'goals', fromJson: _toInt, defaultValue: 0)
  final int goals;

  @JsonKey(name: 'assists', fromJson: _toInt, defaultValue: 0)
  final int assists;

  const PlayerStats({this.matchesPlayed = 0, this.goals = 0, this.assists = 0});

  factory PlayerStats.fromJson(Map<String, dynamic> json) => _$PlayerStatsFromJson(json);

  Map<String, dynamic> toJson() => _$PlayerStatsToJson(this);
}

@JsonSerializable()
class PlayerLocationDistance {
  @JsonKey(name: 'location')
  final String? location;

  @JsonKey(name: 'distance', fromJson: _toNullableDouble)
  final double? distance;

  const PlayerLocationDistance({this.location, this.distance});

  factory PlayerLocationDistance.fromJson(Map<String, dynamic> json) =>
      _$PlayerLocationDistanceFromJson(json);

  Map<String, dynamic> toJson() => _$PlayerLocationDistanceToJson(this);
}

int _toInt(dynamic value) {
  return _toNullableInt(value) ?? 0;
}

double? _toNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString().trim());
}

String? _toNullableString(dynamic value) {
  if (value == null) return null;
  return value.toString();
}

double _toDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}

// int _toInt(dynamic value) {
//   if (value == null) return 0;
//   if (value is int) return value;
//   if (value is num) return value.toInt();
//   if (value is String) return int.tryParse(value) ?? 0;
//   return 0;
// }

int? _toNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString().trim());
}

dynamic _toIntToJson(int value) => value;

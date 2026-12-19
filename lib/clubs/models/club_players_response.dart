class ClubPlayersResponse {
  final bool success;
  final ClubPlayersPaginatedData? data;

  ClubPlayersResponse({
    required this.success,
    this.data,
  });

  factory ClubPlayersResponse.fromJson(Map<String, dynamic> json) {
    return ClubPlayersResponse(
      success: json['success'] as bool? ?? false,
      data: json['data'] != null && json['data'] is Map<String, dynamic>
          ? ClubPlayersPaginatedData.fromJson(json['data'] as Map<String, dynamic>)
          : null,
    );
  }
}

class ClubPlayersPaginatedData {
  final int currentPage;
  final List<ClubPlayerModel> players;
  final int from;
  final int lastPage;
  final int perPage;
  final int to;
  final int total;
  final String? firstPageUrl;
  final String? lastPageUrl;
  final String? nextPageUrl;
  final String? prevPageUrl;

  ClubPlayersPaginatedData({
    required this.currentPage,
    required this.players,
    required this.from,
    required this.lastPage,
    required this.perPage,
    required this.to,
    required this.total,
    this.firstPageUrl,
    this.lastPageUrl,
    this.nextPageUrl,
    this.prevPageUrl,
  });

  factory ClubPlayersPaginatedData.fromJson(Map<String, dynamic> json) {
    final rawList = json['data'];
    List<ClubPlayerModel> parsedPlayers = [];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          parsedPlayers.add(ClubPlayerModel.fromJson(item));
        } else if (item is Map) {
          parsedPlayers.add(ClubPlayerModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return ClubPlayersPaginatedData(
      currentPage: (json['current_page'] as num?)?.toInt() ?? 1,
      players: parsedPlayers,
      from: (json['from'] as num?)?.toInt() ?? 0,
      lastPage: (json['last_page'] as num?)?.toInt() ?? 1,
      perPage: (json['per_page'] as num?)?.toInt() ?? 10,
      to: (json['to'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
      firstPageUrl: json['first_page_url'] as String?,
      lastPageUrl: json['last_page_url'] as String?,
      nextPageUrl: json['next_page_url'] as String?,
      prevPageUrl: json['prev_page_url'] as String?,
    );
  }
}

class ClubPlayerModel {
  final int userId;
  final String firstname;
  final String lastname;
  final String email;
  final String? imageUrl;
  final int? age;
  final String? primarySport;
  final String? clubAffiliation;
  final String? skillLevel;
  final PlayerStats? playerStats;
  final LocationDistance? locationDistance;
  final String? availability;
  final String? medicalNotes;
  final String? languageSpoken;

  ClubPlayerModel({
    required this.userId,
    required this.firstname,
    required this.lastname,
    required this.email,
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

  String get fullName {
    final first = firstname.trim();
    final last = lastname.trim();
    if (first.isEmpty && last.isEmpty) return 'Player';
    if (first.isEmpty) return last;
    if (last.isEmpty) return first;
    return '$first $last';
  }

  factory ClubPlayerModel.fromJson(Map<String, dynamic> json) {
    return ClubPlayerModel(
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      firstname: json['firstname'] as String? ?? '',
      lastname: json['lastname'] as String? ?? '',
      email: json['email'] as String? ?? '',
      imageUrl: json['image_url'] as String?,
      age: (json['age'] as num?)?.toInt(),
      primarySport: json['primary_sport'] as String?,
      clubAffiliation: json['club_affiliation'] as String?,
      skillLevel: json['skill_level'] as String?,
      playerStats: json['player_stats'] != null && json['player_stats'] is Map
          ? PlayerStats.fromJson(Map<String, dynamic>.from(json['player_stats'] as Map))
          : null,
      locationDistance: json['location_distance'] != null && json['location_distance'] is Map
          ? LocationDistance.fromJson(Map<String, dynamic>.from(json['location_distance'] as Map))
          : null,
      availability: json['availability'] as String?,
      medicalNotes: json['medical_notes'] as String?,
      languageSpoken: json['language_spoken']?.toString(),
    );
  }
}

class PlayerStats {
  final int matchesPlayed;
  final int goals;
  final int assists;

  PlayerStats({
    this.matchesPlayed = 0,
    this.goals = 0,
    this.assists = 0,
  });

  factory PlayerStats.fromJson(Map<String, dynamic> json) {
    return PlayerStats(
      matchesPlayed: (json['matches_played'] as num?)?.toInt() ?? 0,
      goals: (json['goals'] as num?)?.toInt() ?? 0,
      assists: (json['assists'] as num?)?.toInt() ?? 0,
    );
  }
}

class LocationDistance {
  final String? location;
  final dynamic distance;

  LocationDistance({
    this.location,
    this.distance,
  });

  factory LocationDistance.fromJson(Map<String, dynamic> json) {
    return LocationDistance(
      location: json['location'] as String?,
      distance: json['distance'],
    );
  }
}

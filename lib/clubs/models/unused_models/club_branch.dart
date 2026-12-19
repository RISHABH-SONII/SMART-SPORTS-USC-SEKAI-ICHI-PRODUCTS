class ClubBranch {
  final int id;
  final String clubName;
  final List<String> sportsNames;

  ClubBranch({
    required this.id,
    required this.clubName,
    required this.sportsNames,
  });

  factory ClubBranch.fromJson(Map<String, dynamic> json) {
    return ClubBranch(
      id: json['id'],
      clubName: json['club_name'] ?? '',
      sportsNames: (json['sports_names'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
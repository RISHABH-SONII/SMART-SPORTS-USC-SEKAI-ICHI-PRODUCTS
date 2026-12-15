/// Model for Free Membership Plan API (/api/membership-plan-free?user_role={user_role})
class FreeMembershipPlanItem {
  final int id;
  final String userRole;
  final String title;
  final String description;

  const FreeMembershipPlanItem({
    required this.id,
    required this.userRole,
    required this.title,
    required this.description,
  });

  factory FreeMembershipPlanItem.fromJson(Map<String, dynamic> json) {
    return FreeMembershipPlanItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      userRole: json['user_role']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_role': userRole,
      'title': title,
      'description': description,
    };
  }

  /// Normalizes role string to standard backend API role parameter (API uses 'merchandizer')
  static String normalizeRoleForApi(String role) {
    final r = role.toLowerCase().trim();
    if (r == 'merchandiser') return 'merchandizer';
    return r.isEmpty ? 'member' : r;
  }

  /// Normalizes role string to standard app role keys
  static String normalizeRole(String role) {
    final r = role.toLowerCase().trim();
    if (r == 'merchandizer') return 'merchandiser';
    return r.isEmpty ? 'member' : r;
  }

  /// Extracts individual benefit lines from the newline-separated description
  List<String> get benefitsList {
    if (description.isEmpty) return const [];
    return description
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  /// Cleans numbering/bullets like "1. ", "1) ", "• " from benefit line
  static String cleanBenefitLine(String line) {
    final trimmed = line.trim();
    final match = RegExp(r'^(\d+[\.\)\-]|\•|\-|\*)\s*').firstMatch(trimmed);
    if (match != null) {
      final cleaned = trimmed.substring(match.end).trim();
      if (cleaned.isNotEmpty) return cleaned;
    }
    return trimmed;
  }
}

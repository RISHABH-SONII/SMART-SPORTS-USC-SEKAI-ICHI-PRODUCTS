class ComplaintUserItem {
  final int id;
  final int userId;
  final String name;
  final String? email;
  final String? userRole;
  final String? clubName;
  final int? clubParentId;
  final String? branchName;

  ComplaintUserItem({
    required this.id,
    required this.userId,
    required this.name,
    this.email,
    this.userRole,
    this.clubName,
    this.clubParentId,
    this.branchName,
  });

  factory ComplaintUserItem.fromJson(Map<String, dynamic> json) {
    return ComplaintUserItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      userId: json['user_id'] is int
          ? json['user_id'] as int
          : int.tryParse(json['user_id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString(),
      userRole: json['user_role']?.toString(),
      clubName: json['club_name']?.toString(),
      clubParentId: json['club_parent_id'] is int
          ? json['club_parent_id'] as int
          : int.tryParse(json['club_parent_id']?.toString() ?? ''),
      branchName: json['branch_name']?.toString(),
    );
  }

  String get displayName {
    if (clubName != null && clubName!.trim().isNotEmpty) {
      return clubName!.trim();
    }
    if (branchName != null && branchName!.trim().isNotEmpty) {
      return '$name ($branchName)'.trim();
    }
    return name.trim().isNotEmpty ? name.trim() : 'ID #$id';
  }
}

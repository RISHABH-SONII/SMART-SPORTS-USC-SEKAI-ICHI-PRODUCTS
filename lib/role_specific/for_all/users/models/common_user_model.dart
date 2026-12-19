class CommonUserModel {
  final int id;
  final String? username;
  final String? companyName;
  final String? department;
  final String? designation;
  final String? userRole;
  final String? mobileNumber;
  final String? email;

  CommonUserModel({
    required this.id,
    this.username,
    this.companyName,
    this.department,
    this.designation,
    this.userRole,
    this.mobileNumber,
    this.email,
  });

  factory CommonUserModel.fromJson(Map<String, dynamic> json) {
    return CommonUserModel(
      id: json['id'] as int? ?? 0,
      username: json['username'] as String?,
      companyName: json['company_name'] as String?,
      department: json['department'] as String?,
      designation: json['designation'] as String?,
      userRole: json['user_role'] as String?,
      mobileNumber: json['mobile_number'] as String?,
      email: json['email'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'company_name': companyName,
      'department': department,
      'designation': designation,
      'user_role': userRole,
      'mobile_number': mobileNumber,
      'email': email,
    };
  }
}

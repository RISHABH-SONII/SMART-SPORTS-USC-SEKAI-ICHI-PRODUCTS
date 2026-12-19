class CommonUserQueryParams {
  int page;
  int perPage;
  String orderBy;
  String commonSearch;
  String username;
  String companyName;
  String department;
  String designation;
  String rolename;
  String mobileNo;
  String email;
  String userListType;
  String? allUsers;

  CommonUserQueryParams({
    this.page = 1,
    this.perPage = 10,
    this.orderBy = 'id|DESC',
    this.commonSearch = '',
    this.username = '',
    this.companyName = '',
    this.department = '',
    this.designation = '',
    this.rolename = '',
    this.mobileNo = '',
    this.email = '',
    this.userListType = '',
    this.allUsers,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'page': page.toString(),
      'perPage': perPage.toString(),
      'orderBy': orderBy,
    };

    if (commonSearch.isNotEmpty) map['common_search'] = commonSearch;
    if (username.isNotEmpty) map['username'] = username;
    if (companyName.isNotEmpty) map['company_name'] = companyName;
    if (department.isNotEmpty) map['department'] = department;
    if (designation.isNotEmpty) map['designation'] = designation;
    if (rolename.isNotEmpty) map['rolename'] = rolename;
    if (mobileNo.isNotEmpty) map['mobile_no'] = mobileNo;
    if (email.isNotEmpty) map['email'] = email;
    if (userListType.isNotEmpty) map['user_list_type'] = userListType;
    if (allUsers != null && allUsers!.isNotEmpty) map['all_users'] = allUsers;

    return map;
  }

  CommonUserQueryParams copyWith({
    int? page,
    int? perPage,
    String? orderBy,
    String? commonSearch,
    String? username,
    String? companyName,
    String? department,
    String? designation,
    String? rolename,
    String? mobileNo,
    String? email,
    String? userListType,
    String? allUsers,
  }) {
    return CommonUserQueryParams(
      page: page ?? this.page,
      perPage: perPage ?? this.perPage,
      orderBy: orderBy ?? this.orderBy,
      commonSearch: commonSearch ?? this.commonSearch,
      username: username ?? this.username,
      companyName: companyName ?? this.companyName,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      rolename: rolename ?? this.rolename,
      mobileNo: mobileNo ?? this.mobileNo,
      email: email ?? this.email,
      userListType: userListType ?? this.userListType,
      allUsers: allUsers ?? this.allUsers,
    );
  }
}

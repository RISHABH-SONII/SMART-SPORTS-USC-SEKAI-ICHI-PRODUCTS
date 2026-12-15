import 'package:smart_sports/role_specific/for_all/users/models/common_user_model.dart';

class CommonUserPaginationModel {
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;
  final List<CommonUserModel> data;

  CommonUserPaginationModel({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
    required this.data,
  });

  factory CommonUserPaginationModel.fromJson(Map<String, dynamic> json) {
    return CommonUserPaginationModel(
      currentPage: json['current_page'] as int? ?? 1,
      lastPage: json['last_page'] as int? ?? 1,
      perPage: json['per_page'] as int? ?? 10,
      total: json['total'] as int? ?? 0,
      data: (json['data'] as List<dynamic>?)
              ?.map((e) => CommonUserModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  CommonUserPaginationModel copyWith({
    int? currentPage,
    int? lastPage,
    int? perPage,
    int? total,
    List<CommonUserModel>? data,
  }) {
    return CommonUserPaginationModel(
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      perPage: perPage ?? this.perPage,
      total: total ?? this.total,
      data: data ?? this.data,
    );
  }
}

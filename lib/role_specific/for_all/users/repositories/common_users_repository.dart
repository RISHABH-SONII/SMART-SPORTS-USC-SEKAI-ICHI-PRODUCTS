import 'dart:io';
import 'dart:convert';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_pagination_model.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_query_params.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_model.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_profile_model.dart';
import 'package:smart_sports/role_specific/for_all/users/models/common_user_subscription_model.dart';

import 'package:smart_sports/core/config/api_config.dart';

import 'package:smart_sports/core/exceptions/api_exception.dart';
import '../../../../common/models/api_response.dart';
import '../../../../common/repository/base_repository.dart';

class CommonUsersRepository extends BaseRepository {
  Future<CommonUserPaginationModel> getUsers(
    CommonUserQueryParams params,
    String endpoint,
  ) async {
    return await handleResponse(
      networkClient.get<CommonUserPaginationModel>(
        '${ApiConfig.apiBaseUrl}$endpoint', // Use the dynamic endpoint
        queryParameters: params.toMap(),
        fromJson: (data) {
          final json = data as Map<String, dynamic>;
          // Structure based on standard Laravel pagination wrap: { success: true, data: { current_page: ..., data: [...] } }
          // Assuming NetworkClient unwraps 'data' automatically if it's ApiResponse? No, it returns data.
          // Let's parse it safely:
          var rawData = json;
          if (json.containsKey('data') && json['data'] is Map) {
            rawData = json['data'] as Map<String, dynamic>;
            if (rawData.containsKey('data') && rawData['data'] is Map) {
              rawData =
                  rawData['data']
                      as Map<String, dynamic>; // Sometimes it's nested
            }
          }
          return CommonUserPaginationModel.fromJson(rawData);
        },
      ),
    );
  }

  Future<ApiResponse<dynamic>> addUser(
    Map<String, String> fields,
    File? companyLogo, {
    int userId = 0,
  }) async {
    return await networkClient.postMultipart<dynamic>(
      '${ApiConfig.apiBaseUrl}/users-add/$userId',
      fields: fields,
      fileFieldName: 'company_logo',
      file: companyLogo,
    );
  }

  Future<ApiResponse<dynamic>> deleteUser(int id) async {
    return await networkClient.delete<dynamic>(
      '${ApiConfig.apiBaseUrl}/users-del/$id',
    );
  }

  Future<CommonUserProfileModel> getUserProfile(int id) async {
    return await handleResponse(
      networkClient.get<CommonUserProfileModel>(
        '${ApiConfig.apiBaseUrl}/user-profile/$id',
        fromJson: (data) {
          final json = data as Map<String, dynamic>;
          var rawData = json;
          if (json.containsKey('data') && json['data'] is Map) {
            rawData = json['data'] as Map<String, dynamic>;
          }
          return CommonUserProfileModel.fromJson(rawData);
        },
      ),
    );
  }

  Future<Map<String, dynamic>> getBankDetails(int id) async {
    try {
      return await handleResponse(
        networkClient.get<Map<String, dynamic>>(
          '${ApiConfig.apiBaseUrl}/profile/bank-details/$id',
          fromJson: (data) {
            if (data == null || data == '') return <String, dynamic>{};
            if (data is String) {
              try {
                // Try to decode in case it is a stringified JSON
                final decoded = jsonDecode(data);
                if (decoded is Map<String, dynamic>) {
                  data = decoded;
                } else {
                  return <String, dynamic>{};
                }
              } catch (_) {
                return <String, dynamic>{};
              }
            }
            if (data is Map) {
              final json = Map<String, dynamic>.from(data);
              var map = json;
              if (map.containsKey('data') && map['data'] is Map) {
                map = Map<String, dynamic>.from(map['data'] as Map);
              }
              if (map.containsKey('bank_details') && map['bank_details'] is Map) {
                map = Map<String, dynamic>.from(map['bank_details'] as Map);
              }
              return map;
            }
            return <String, dynamic>{};
          },
        ),
      );
    } catch (e) {
      if (e is ApiException &&
          (e.statusCode == 404 ||
              e.message.toLowerCase().contains('not found') ||
              e.message.contains('404'))) {
        return <String, dynamic>{};
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getClubBranches(int id) async {
    try {
      return await handleResponse(
        networkClient.get<Map<String, dynamic>>(
          '${ApiConfig.apiBaseUrl}/profile/branches/$id',
          fromJson: (data) {
            if (data == null || data == '') return <String, dynamic>{};
            if (data is Map) {
              final json = Map<String, dynamic>.from(data);
              if (json.containsKey('data') && json['data'] is Map) {
                return json['data'] as Map<String, dynamic>;
              }
              return json;
            }
            return <String, dynamic>{};
          },
        ),
      );
    } catch (e) {
      if (e is ApiException &&
          (e.statusCode == 404 ||
              e.message.toLowerCase().contains('not found') ||
              e.message.contains('404'))) {
        return <String, dynamic>{};
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getFreelancerCompanyDetails(int id) async {
    try {
      return await handleResponse(
        networkClient.get<Map<String, dynamic>>(
          '${ApiConfig.apiBaseUrl}/profile/company-details/$id',
          fromJson: (data) {
            if (data == null || data == '') return <String, dynamic>{};
            if (data is Map) {
              final json = Map<String, dynamic>.from(data);
              if (json.containsKey('data') && json['data'] is Map) {
                return json['data'] as Map<String, dynamic>;
              }
              return json;
            }
            return <String, dynamic>{};
          },
        ),
      );
    } catch (e) {
      if (e is ApiException &&
          (e.statusCode == 404 ||
              e.message.toLowerCase().contains('not found') ||
              e.message.contains('404'))) {
        return <String, dynamic>{};
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getCoachAssociatedClubs(int id) async {
    try {
      return await handleResponse(
        networkClient.get<Map<String, dynamic>>(
          '${ApiConfig.apiBaseUrl}/profile/associated-clubs/$id',
          fromJson: (data) {
            if (data == null || data == '') return <String, dynamic>{};
            if (data is String) {
              try {
                final decoded = jsonDecode(data);
                if (decoded is Map<String, dynamic>) {
                  data = decoded;
                } else {
                  return <String, dynamic>{};
                }
              } catch (_) {
                return <String, dynamic>{};
              }
            }
            if (data is! Map) return <String, dynamic>{};
            final json = Map<String, dynamic>.from(data);
            if (json.containsKey('data') && json['data'] is Map) {
              return Map<String, dynamic>.from(json['data'] as Map);
            }
            return json;
          },
        ),
      );
    } catch (e) {
      if (e is ApiException &&
          (e.statusCode == 404 ||
              e.message.toLowerCase().contains('not found') ||
              e.message.contains('404'))) {
        return <String, dynamic>{};
      }
      rethrow;
    }
  }

  // Fallback to mock data in case API fails
  CommonUserPaginationModel getMockUsers(CommonUserQueryParams params) {
    var list = [
      CommonUserModel(
        id: 1,
        username: 'John Doe',
        companyName: 'Acme Corp',
        department: 'Engineering',
        designation: 'Senior Dev',
        userRole: 'Staff',
        mobileNumber: '1234567890',
        email: 'john@example.com',
      ),
      CommonUserModel(
        id: 2,
        username: 'Jane Smith',
        companyName: 'Acme Corp',
        department: 'Design',
        designation: 'Lead Designer',
        userRole: 'Staff',
        mobileNumber: '0987654321',
        email: 'jane@example.com',
      ),
    ];

    if (params.commonSearch.isNotEmpty) {
      final q = params.commonSearch.toLowerCase();
      list = list
          .where(
            (u) =>
                (u.username ?? '').toLowerCase().contains(q) ||
                (u.email ?? '').toLowerCase().contains(q),
          )
          .toList();
    }

    return CommonUserPaginationModel(
      currentPage: params.page,
      lastPage: 1,
      perPage: params.perPage,
      total: list.length,
      data: list,
    );
  }

  Future<CommonUserSubscriptionResponse> getProfileSubscriptions(int userId) async {
    return await handleResponse(
      networkClient.get<CommonUserSubscriptionResponse>(
        '${ApiConfig.apiBaseUrl}/profile/subscriptions/$userId',
        fromJson: (data) {
          if (data == null || data == '') {
            return CommonUserSubscriptionResponse(success: false);
          }
          if (data is String) {
            try {
              final decoded = jsonDecode(data);
              if (decoded is Map<String, dynamic>) {
                data = decoded;
              }
            } catch (_) {}
          }
          if (data is Map) {
            return CommonUserSubscriptionResponse.fromJson(Map<String, dynamic>.from(data));
          }
          return CommonUserSubscriptionResponse(success: false);
        },
      ),
    );
  }
}

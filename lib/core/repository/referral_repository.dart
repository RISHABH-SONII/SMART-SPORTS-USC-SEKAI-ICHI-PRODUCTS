import 'dart:io';

import 'package:smart_sports/common/models/api_models.dart';

import '../../common/repository/base_repository.dart';
import '../constants/api_endpoints.dart';

/// Repository for handling Referral-related API calls
class ReferralRepository extends BaseRepository {
  /// Get paginated list of referrals
  Future<ReferralListData> getReferrals({
    int page = 1,
    int perPage = 10,
    Map<String, dynamic>? filters,
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'perPage': perPage.toString(),
    };

    if (filters != null) {
      filters.forEach((key, value) {
        if (value != null && key != 'perPage') {
          queryParams[key] = value.toString();
        }
      });
    }

    return await handleResponse(
      networkClient.get<ReferralListData>(
        ApiEndpoints.getReferralsUrl(),
        queryParameters: queryParams,
        fromJson: (data) {
          final json = data as Map<String, dynamic>;
          return ReferralListData.fromJson(json['data'] as Map<String, dynamic>);
        },
      ),
    );
  }

  /// Send an invitation to one or more emails
  Future<void> inviteReferral({
    required List<String> emails,
    required String message,
    File? attachment,
  }) async {
    for (final email in emails) {
      if (attachment != null) {
        final response = await networkClient.postMultipart(
          ApiEndpoints.getInviteUrl(),
          fields: {'email': email, 'message': message},
          fileFieldName: 'file',
          file: attachment,
        );

        if (!response.success) {
          throw Exception(response.message);
        }
      } else {
        final response = await networkClient.post(
          ApiEndpoints.getInviteUrl(),
          body: {'email': email, 'message': message},
        );

        if (!response.success) {
          throw Exception(response.message);
        }
      }
    }
  }

  /// Get referral statistics
  Future<Map<String, dynamic>> getReferralStats() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getReferralStatsUrl(),
      fromJson: (data) {
        final json = data as Map<String, dynamic>;
        return json['data'] as Map<String, dynamic>? ?? <String, dynamic>{};
      },
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    } else {
      throw Exception(response.message);
    }
  }

  /// Resend a referral invitation
  Future<void> resendReferral({
    required int referralId,
    required String email,
    required String message,
  }) async {
    final response = await networkClient.post(
      ApiEndpoints.getReminderReferralUrl(referralId),
      body: {'email': email, 'message': message},
    );

    if (!response.success) {
      throw Exception(response.message);
    }
  }

  /// Delete a referral
  Future<void> deleteReferral(int referralId) async {
    final response = await networkClient.delete(
      ApiEndpoints.getDeleteReferralUrl(referralId),
    );

    if (!response.success) {
      throw Exception(response.message);
    }
  }
}

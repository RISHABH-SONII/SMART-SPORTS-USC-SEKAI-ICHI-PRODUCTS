import 'package:flutter/foundation.dart';
import 'package:smart_sports/common/repository/base_repository.dart';
import 'package:smart_sports/core/constants/api_endpoints.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';

import '../models/user_financial_model.dart';

/// Repository for fetching Profile -> Financials summary data (`/users-financial/{userId}`).
class UserFinancialRepository extends BaseRepository {
  Future<UserFinancialData> getUserFinancial(
    UserFinancialQueryParams params,
  ) async {
    try {
      final url = ApiEndpoints.getUserFinancial(params.userId);
      final queryParams = params.toQueryParameters();
      debugPrint(
        '📊 [UserFinancialRepository] GET $url | Params: $queryParams',
      );
      return await handleResponse(
        networkClient.get<UserFinancialData>(
          url,
          queryParameters: queryParams.isEmpty ? null : queryParams,
          requiresAuth: true,
          fromJson: (json) {
            if (json is Map<String, dynamic>) {
              return UserFinancialData.fromJson(json);
            }
            if (json is Map) {
              return UserFinancialData.fromJson(
                Map<String, dynamic>.from(json),
              );
            }
            return UserFinancialData.empty();
          },
        ),
      );
    } on ApiException catch (e) {
      debugPrint(
        '⚠️ [UserFinancialRepository] /users-financial error (${e.statusCode}): ${e.message}',
      );
      return UserFinancialData.empty();
    } catch (e) {
      debugPrint(
        '⚠️ [UserFinancialRepository] /users-financial error: $e',
      );
      return UserFinancialData.empty();
    }
  }
}

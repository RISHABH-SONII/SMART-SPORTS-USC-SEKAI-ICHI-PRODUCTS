import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/common/models/api_response.dart';

import '../../common/repository/base_repository.dart';
import '../constants/api_endpoints.dart';
import '../exceptions/api_exception.dart';

class SiteSettingsRepository extends BaseRepository {
  /// Fetch site settings
  /// By default, fetches with all keys revealed (paypalEdit=1, stripeEdit=1)
  /// as configured in ApiEndpoints.getSiteSettingsUrl default parameters.
  Future<SiteSettingResponse> fetchSiteSettings() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getSiteSettingsUrl(),
      requiresAuth: true,
      fromJson: null, // Get full response to parse manually
    );

    if (response.success && response.hasData) {
      final fullResponse = response.dataOrThrow;
      return SiteSettingResponse.fromJson(fullResponse);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  /// Update site settings
  Future<ApiResponse<Map<String, dynamic>>> updateSiteSettings(
    Map<String, dynamic> data,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getUpdateSiteSettingsUrl(),
      body: data,
      requiresAuth: true,
    );

    if (response.success) {
      return response;
    }

    throw ApiException(
      message: response.message.isNotEmpty
          ? response.message
          : 'Failed to update site settings',
      statusCode: response.statusCode ?? 0,
    );
  }
}

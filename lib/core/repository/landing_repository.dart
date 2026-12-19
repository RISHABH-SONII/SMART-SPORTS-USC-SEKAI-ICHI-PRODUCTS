import '../../common/repository/base_repository.dart';
import '../../onboarding/models/landing_data_model.dart';
import '../config/api_config.dart';
import '../constants/api_endpoints.dart';
import '../exceptions/api_exception.dart';

class LandingRepository extends BaseRepository {
  Future<LandingDataModel> getLandingData({
    required bool requiresAuth,
    double? latitude,
    double? longitude,
    String? type,
    String? sportName,
    String? date,
    String? time,
  }) async {
    final String url = requiresAuth
        ? '${ApiConfig.apiBaseUrl}/courts/landing'
        : '${ApiConfig.apiBaseUrl}/public/courts';

    final Map<String, String> queryParams = requiresAuth
        ? {}
        : {
            if (latitude != null) 'user_latitude': latitude.toString(),
            if (longitude != null) 'user_longitude': longitude.toString(),
          };

    if (type != null) {
      queryParams['type'] = type;
    }
    if (sportName != null) {
      queryParams['sport_name'] = sportName;
    }
    if (date != null) {
      queryParams['date'] = date;
    }
    if (time != null) {
      queryParams['time'] = time;
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      queryParameters: queryParams,
      requiresAuth: requiresAuth,
    );

    if (response.success && response.data != null) {
      return LandingDataModel.fromJson(response.data!);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  Future<bool> submitRatingReview({
    required String roleType,
    required int roleId,
    required double rating,
    required String review,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getRatingReviewUrl(),
      body: {
        'role_type': roleType,
        'role_id': roleId,
        'rating': rating,
        'review': review,
      },
      requiresAuth: true,
    );

    if (response.success) {
      return true;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }
}

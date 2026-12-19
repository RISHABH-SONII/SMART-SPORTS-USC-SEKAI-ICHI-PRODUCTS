import '../../../../../common/repository/base_repository.dart';
import '../../../../../core/constants/api_endpoints.dart';
import '../../../../../core/exceptions/api_exception.dart';
import '../../../../../common/models/api_response.dart';
import '../models/business_days_model.dart';

class BusinessDaysRepository extends BaseRepository {
  Future<BusinessDaysModel> getBusinessDays() async {
    final response = await networkClient.get<BusinessDaysModel>(
      ApiEndpoints.getClubBusinessDaysUrl(),
      requiresAuth: true,
      fromJson: (json) {
        final raw = json is Map<String, dynamic>
            ? json
            : Map<String, dynamic>.from(json as Map);
        final data = raw['data'] is Map
            ? Map<String, dynamic>.from(raw['data'] as Map)
            : raw;
        return BusinessDaysModel.fromJson(data);
      },
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message.isNotEmpty
          ? response.message
          : 'Failed to fetch business days settings.',
      statusCode: response.statusCode ?? 0,
    );
  }

  Future<ApiResponse<BusinessDaysModel?>> updateBusinessDays(
    BusinessDaysModel model,
  ) async {
    final response = await networkClient.post<BusinessDaysModel?>(
      ApiEndpoints.getClubBusinessDaysUrl(),
      body: model.toUpdateJson(),
      requiresAuth: true,
      fromJson: (json) {
        if (json is! Map) return null;
        final raw = Map<String, dynamic>.from(json);
        final data = raw['data'];
        if (data is Map) {
          final dataMap = Map<String, dynamic>.from(data);
          final hasBusinessDaysPayload = dataMap.containsKey('weekdays') ||
              dataMap.containsKey('weekends') ||
              dataMap.containsKey('court_closed');
          if (!hasBusinessDaysPayload) return null;

          final parsed = BusinessDaysModel.fromJson(dataMap);
          return parsed.allDays.isEmpty && model.allDays.isNotEmpty
              ? parsed.copyWith(allDays: model.allDays)
              : parsed;
        }
        return null;
      },
    );

    return response;
  }

  Future<ApiResponse<dynamic>> deleteHoliday(String holidayDate) async {
    return networkClient.delete<dynamic>(
      ApiEndpoints.getClubBusinessDaysUrl(),
      body: {'holiday_date': NationalHolidayItem.normalizeApiDate(holidayDate)},
      requiresAuth: true,
    );
  }
}

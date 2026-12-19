import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../../common/repository/base_repository.dart';
import '../../core/config/api_config.dart';
import '../../core/exceptions/api_exception.dart';
import '../models/corporate_health_benefits_response.dart';
import '../models/dashboard_countries_response.dart';
import '../models/dashboard_events_response.dart';
import '../models/global_subscribers_response.dart';
import '../models/most_played_sports_response.dart';
import '../models/revenue_response.dart';
import '../models/utilisation_response.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final isAuthenticated = ref.watch(isAuthenticatedProvider);
  return DashboardRepository(isAuthenticated: isAuthenticated);
});

class DashboardRepository extends BaseRepository {
  final bool isAuthenticated;

  DashboardRepository({required this.isAuthenticated});

  String get _basePath => isAuthenticated ? '/dashboard' : '/public/dashboard';
  Future<DashboardCountriesResponse> getCountriesReach({
    List<String> countries = const [],
    List<String> roles = const [],
  }) async {
    final String url = '${ApiConfig.apiBaseUrl}$_basePath/countries';

    final Map<String, dynamic> queryParams = {};
    if (countries.isNotEmpty) {
      queryParams['countries[]'] = countries;
    }
    if (roles.isNotEmpty) {
      queryParams['roles[]'] = roles;
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      queryParameters: queryParams,
      requiresAuth: isAuthenticated,
    );

    if (response.success && response.data != null) {
      return DashboardCountriesResponse.fromJson(response.data!);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<GlobalSubscribersResponse> getGlobalSubscribers() async {
    final String url = '${ApiConfig.apiBaseUrl}$_basePath/global-subscribers';

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      requiresAuth: isAuthenticated,
    );

    if (response.success && response.data != null) {
      return GlobalSubscribersResponse.fromJson(response.data!);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<DashboardEventsResponse> getDashboardEvents({
    List<String> countries = const [],
  }) async {
    final String url = '${ApiConfig.apiBaseUrl}$_basePath/events';

    final Map<String, dynamic> queryParams = {};
    if (countries.isNotEmpty) {
      queryParams['countries[]'] = countries;
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      queryParameters: queryParams,
      requiresAuth: isAuthenticated,
    );

    if (response.success && response.data != null) {
      return DashboardEventsResponse.fromJson(response.data!);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<MostPlayedSportsResponse> getMostPlayedSports({int? year, String? range}) async {
    final String url = '${ApiConfig.apiBaseUrl}$_basePath/most-played-sports';

    final Map<String, dynamic> queryParams = {};
    if (year != null) {
      queryParams['year'] = year.toString();
    }
    if (range != null && range != 'All') {
      queryParams['range'] = range;
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      queryParameters: queryParams,
      requiresAuth: isAuthenticated,
    );

    // The API uses "status" instead of "success"
    if (response.data != null && response.data!['status'] == true) {
      return MostPlayedSportsResponse.fromJson(response.data!);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<UtilisationResponse> getUtilisation({
    String? filterByCourts,
    String? filterByCoach,
  }) async {
    final String url = '${ApiConfig.apiBaseUrl}$_basePath/utilisation';

    final Map<String, dynamic> queryParams = {};
    if (filterByCourts != null) {
      queryParams['filter_by_courts'] = filterByCourts;
    }
    if (filterByCoach != null) {
      queryParams['filter_by_coach'] = filterByCoach;
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      queryParameters: queryParams,
      requiresAuth: isAuthenticated,
    );

    if (response.data != null && response.data!['status'] == true) {
      return UtilisationResponse.fromJson(response.data!);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<CorporateHealthBenefitsResponse> getCorporateHealthBenefits({
    int? year,
    String? filter,
  }) async {
    final String url = '${ApiConfig.apiBaseUrl}$_basePath/corporate-health-benefits';

    final Map<String, dynamic> queryParams = {};
    if (year != null) {
      queryParams['year'] = year.toString();
    }
    if (filter != null && filter != 'All') {
      queryParams['range'] = filter;
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      queryParameters: queryParams,
      requiresAuth: isAuthenticated,
    );

    if (response.data != null && response.data!['status'] == true) {
      return CorporateHealthBenefitsResponse.fromJson(response.data!);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<RevenueResponse> getRevenue({int? freelancerYear, int? merchandiserYear}) async {
    final String url = '${ApiConfig.apiBaseUrl}$_basePath/revenue';

    final Map<String, dynamic> queryParams = {};
    if (freelancerYear != null) {
      queryParams['freelancer_year'] = freelancerYear.toString();
    }
    if (merchandiserYear != null) {
      queryParams['merchandiser_year'] = merchandiserYear.toString();
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      queryParameters: queryParams,
      requiresAuth: isAuthenticated,
    );

    // Some APIs wrap it in data, some don't. Our model handles both.
    if (response.data != null) {
      return RevenueResponse.fromJson(response.data!);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }
}

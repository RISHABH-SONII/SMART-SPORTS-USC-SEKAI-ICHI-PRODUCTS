import 'package:smart_sports/clubs/models/city_response.dart';
import 'package:smart_sports/clubs/models/club_detail_response.dart';
import 'package:smart_sports/clubs/models/all_coaches_response.dart';
import 'package:smart_sports/clubs/models/club_players_response.dart';

import '../../common/models/nearby_club_branch.dart';
import '../../common/repository/base_repository.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/services/map_service.dart';
import '../models/club_list_response.dart';
import '../models/toggle_favourite_response.dart';

class ClubsRepository extends BaseRepository {
  Future<AllCoachesResponse> getAllCoaches({int? page, int? perPage}) async {
    final url = ApiEndpoints.getAllCoachesListUrl(page: page, perPage: perPage);
    print('🚀 [ClubsRepository] Fetching All Coaches: $url');
    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      requiresAuth: true,
      fromJson: null,
    );

    print('✅ [ClubsRepository] All Coaches response success: ${response.success}, statusCode: ${response.statusCode}');

    if (response.success && response.hasData) {
      try {
        final parsed = AllCoachesResponse.fromJson(response.dataOrThrow);
        print('📦 [ClubsRepository] Successfully parsed ${parsed.coaches.length} coaches from API');
        return parsed;
      } catch (e, stack) {
        print('❌ [ClubsRepository] JSON parsing error in AllCoachesResponse: $e\n$stack');
        rethrow;
      }
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }
  Future<ClubListResponse> getClubs({
    required String type,
    String? sport,
    String? status,
    String? startTime,
    String? endTime,
    String? days,
    String? startDate,
    String? endDate,
    String? clubName,
    String? coach,
    String? rating,
    String? locationCity,
    String? commonSearch,
    int? page,
    int? perPage,
  }) async {
    final url = ApiEndpoints.getMyClubsUrl(
      type: type,
      sport: sport,
      status: status,
      startTime: startTime,
      endTime: endTime,
      days: days,
      startDate: startDate,
      endDate: endDate,
      clubName: clubName,
      coach: coach,
      rating: rating,
      locationCity: locationCity,
      commonSearch: commonSearch,
      page: page,
      perPage: perPage,
    );

    print('🚀 Clubs API URL: $url');
    print(
      '📌 Filters => type: $type, sport: $sport, status: $status, '
      'startTime: $startTime, endTime: $endTime, days: $days, '
      'startDate: $startDate, endDate: $endDate, '
      'clubName: $clubName, coach: $coach, rating: $rating, locationCity: $locationCity, commonSearch: $commonSearch',
    );

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      requiresAuth: true,
      fromJson: null,
    );

    print('✅ Response success: ${response.success}');
    print('📦 Response hasData: ${response.hasData}');
    print('📝 Response message: ${response.message}');
    print('📊 Response statusCode: ${response.statusCode}');

    if (response.hasData) {
      print('📥 Response data: ${response.dataOrThrow}');
    } else {
      print('📥 Response data: null');
    }

    if (response.success && response.hasData) {
      return ClubListResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<ClubDetailResponse> getClubById(int clubId) async {
    print('🚀 Fetching Details for Club ID: $clubId');
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getClubByIdUrl(clubId),
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      return ClubDetailResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<ToggleFavouriteResponse> toggleFavouriteWithClubId(int clubId) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getToggleFavouriteClubUrl(),
      requiresAuth: true,
      body: {'branch_id': clubId},
      fromJson: null,
    );
    print('⭐ Toggle Favourite branch_id: $clubId');
    print('✅ Response success: ${response.success}');
    print('📝 Response message: ${response.message}');
    print('📊 Response statusCode: ${response.statusCode}');
    print('📥 Response data: ${response.dataOrThrow}');

    if (response.success && response.hasData) {
      return ToggleFavouriteResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<List<NearbyClubBranch>> getNearbyBranches({
    dynamic distanceFrom = '',
    dynamic distanceTo = '',
    required String type,
    dynamic userLatitude = '',
    dynamic userLongitude = '',
    String? startDate = '',
    String? endDate = '',
    String? startTime = '',
    String? endTime = '',
    String? status = 'active',
    String? date,
    String? sport,
    String? cityName,
  }) async {
    if (userLatitude != null && userLongitude != null && userLatitude.toString().isNotEmpty && userLongitude.toString().isNotEmpty) {
      final double? parsedLat = double.tryParse(userLatitude.toString());
      final double? parsedLng = double.tryParse(userLongitude.toString());
      if (parsedLat != null && parsedLng != null) {
        final address = await MapService().coordinatesToAddress(
          parsedLat,
          parsedLng,
        );
        print('==================================================');
        print('🚀 [Nearby Club Branch API Call] getNearbyBranches');
        print('🌐 Lat: $parsedLat, Lng: $parsedLng');
        print('🏠 Address: ${address ?? "Address not found"}');
        print('==================================================');
      }
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getNearbyBranchesUrl(
        distanceFrom: distanceFrom,
        distanceTo: distanceTo,
        type: type,
        userLatitude: userLatitude,
        userLongitude: userLongitude,
        startDate: startDate,
        endDate: endDate,
        startTime: startTime,
        endTime: endTime,
        status: status,
        date: date,
        sport: sport,
        cityName: cityName,
      ),
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      final data = response.dataOrThrow['data'] as Map<String, dynamic>?;
      final branches = data?['branches'] as List<dynamic>? ?? [];
      return branches.map((e) => NearbyClubBranch.fromJson(e)).toList();
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<CityResponse> getCities(String city) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getCitiesUrl(city),
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      return CityResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<bool> toggleFavouriteWithBranchId({required int branchId}) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getToggleFavouriteClubUrl(),
      body: {'branch_id': branchId},
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success) {
      return true;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<ClubPlayersResponse> getClubPlayers({
    required int clubId,
    int page = 1,
    int perPage = 10,
    String? playerName,
    String? age,
    String? skillLevel,
    String? preferredName,
    String? preferredTime,
    String? sortBy,
    String? sortOrder,
    String type = 'branch',
  }) async {
    print('debugging///$preferredName $preferredTime');
    final Map<String, dynamic> queryParams = {
      'page': page.toString(),
      'per_page': perPage.toString(),
      'type': type,
    };

    if (playerName != null && playerName.trim().isNotEmpty) {
      queryParams['player_name'] = playerName.trim();
    }
    if (age != null && age.trim().isNotEmpty) {
      queryParams['age'] = age.trim();
    }
    if (skillLevel != null && skillLevel.trim().isNotEmpty && skillLevel != 'All') {
      queryParams['skill_level'] = skillLevel.trim();
    }
    final effectiveTime = (preferredTime != null && preferredTime.trim().isNotEmpty)
        ? preferredTime.trim()
        : (preferredName != null && preferredName.trim().isNotEmpty)
            ? preferredName.trim()
            : null;

    if (effectiveTime != null &&
        effectiveTime != 'select' &&
        effectiveTime != 'All') {
      queryParams['preferred_day_time'] = "$preferredName $preferredTime";

    }
    if (sortBy != null && sortBy.trim().isNotEmpty) {
      queryParams['sort_by'] = sortBy.trim();
    }
    if (sortOrder != null && sortOrder.trim().isNotEmpty) {
      queryParams['sort_order'] = sortOrder.trim();
    }

    final url = ApiEndpoints.getClubPlayersUrl(clubId);
    print(' [Club Players API] $url');
    print(' [Club Players QueryParams] $queryParams');
    final response = await networkClient.get<ClubPlayersResponse>(
      url,
      queryParameters: queryParams,
      requiresAuth: true,
      fromJson: (json) => ClubPlayersResponse.fromJson(json as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }
}

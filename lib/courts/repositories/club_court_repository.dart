import 'dart:io';

import 'package:smart_sports/courts/add_court_schedule/models/court_schedule_response.dart';
import 'package:smart_sports/courts/models/club_courts_response.dart';
import 'package:smart_sports/courts/models/rating_review_response.dart';

import '../../common/repository/base_repository.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/exceptions/api_exception.dart';
import '../models/branch.dart';
import '../models/branch_sports_response.dart';
import '../models/check_court_booking_request.dart';
import '../models/check_court_booking_response.dart';
import '../models/court_booking_response.dart';
import '../models/court_end_date_response.dart';
import '../models/court_image_upload_item.dart';
import '../models/court_image_upload_response.dart';
import '../models/court_specific_models/court_show_by_id_response.dart';
import '../models/courts_filter.dart';
import '../models/delete_court.dart';
import '../models/delete_court_schedule_response.dart';
import '../models/schedule.dart';
import '../models/schedule_validation_response.dart';
import '../models/slots_response.dart';
import '../models/sport.dart';

class ClubCourtRepository extends BaseRepository {
  // ==========================================================
  // INTERNAL FETCH - CLUB COURTS LIST
  // GET /api/club/courts?per_page=&page=&branch_name=&sport=
  // ==========================================================

  Future<ClubCourtsResponse> _fetch(CourtsFilter filter) async {
    final response = await networkClient.get<ClubCourtsResponse>(
      ApiEndpoints.getClubCourtsUrl(),
      queryParameters: filter.toQuery(),
      requiresAuth: true,
      fromJson: (json) => ClubCourtsResponse.fromJson(json as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  Future<RatingReviewResponse> getRatingReviews({
    required String roleType,
    required int roleId,
    String? search,
    String? commonSearch,
    String? userSearch,
    String? ratingSearch,
    String? reviewSearch,
    String? dateFrom,
    String? dateTo,
    int page = 1,
    int perPage = 10,
    String sortBy = 'rating',
    String sortOrder = 'desc',
  }) async {
    final Map<String, dynamic> queryParams = {
      'role_type': roleType,
      'role_id': roleId.toString(),
      'search': search ?? '',
      'common_search': commonSearch ?? '',
      'user_search': userSearch ?? '',
      'rating_search': ratingSearch ?? '',
      'review_search': reviewSearch ?? '',
      'page': page.toString(),
      'per_page': perPage.toString(),
      'sort_by': sortBy,
      'sort_order': sortOrder,
    };

    if (dateFrom != null && dateFrom.isNotEmpty) queryParams['date_from'] = dateFrom;
    if (dateTo != null && dateTo.isNotEmpty) queryParams['date_to'] = dateTo;

    final response = await networkClient.get<RatingReviewResponse>(
      ApiEndpoints.getRatingReviewUrl(),
      queryParameters: queryParams,
      requiresAuth: true,
      fromJson: (json) => RatingReviewResponse.fromJson(json as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // UPDATE RATING REVIEW STATUS
  // POST /api/rating-review/{id}/status
  // Body: { "review_status": "approved" | "rejected", "status_reason": "" }
  // ==========================================================

  Future<bool> updateRatingReviewStatus({
    required int reviewId,
    required String reviewStatus,
    String statusReason = '',
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.updateRatingReviewStatusUrl(reviewId),
      requiresAuth: true,
      body: {'review_status': reviewStatus, 'status_reason': statusReason},
      fromJson: null,
    );

    if (response.success) {
      return true;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // GET FULL CLUB COURTS RESPONSE
  // ==========================================================

  Future<ClubCourtsResponse> getClubCourts({required CourtsFilter filter}) async {
    return _fetch(filter);
  }

  // ==========================================================
  // GET BRANCH + SPORTS
  // GET /api/club/branch/sports
  // ==========================================================

  Future<BranchSportsResponse> getBranchSports() async {
    final response = await networkClient.get<BranchSportsResponse>(
      ApiEndpoints.getClubBranchSportsUrl(),
      requiresAuth: true,
      fromJson: (json) => BranchSportsResponse.fromJson(json as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // GET COURT SCHEDULE BY BRANCH + SPORT
  // GET /api/club/courts/get-by-id?branch_id=&sport_id=
  // ==========================================================

  Future<CourtScheduleResponse> getCourtById({
    required int branchId,
    required int sportId,
  }) async {
    final response = await networkClient.get<CourtScheduleResponse>(
      ApiEndpoints.getClubCourtByIdUrl(),
      queryParameters: {'branch_id': branchId.toString(), 'sport_id': sportId.toString()},
      requiresAuth: true,
      fromJson: (json) => CourtScheduleResponse.fromJson(json as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // GET SLOTS BY DATE
  // GET /api/get-slots?sport_id=&club_id=&date=
  // ==========================================================

  Future<SlotsResponse> getSlots({
    required int sportId,
    required int clubId,
    required int branchId,
    String? date,
  }) async {
    final queryParams = <String, String>{
      'sport_id': sportId.toString(),
      'club_id': clubId.toString(),
      'branch_id': branchId.toString(),

      if (date != null && date.trim().isNotEmpty) 'date': date.trim(),
    };

    final response = await networkClient.get<SlotsResponse>(
      ApiEndpoints.getSlotsUrl(),
      queryParameters: queryParams,
      requiresAuth: true,
      fromJson: (json) => SlotsResponse.fromJson(json as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // SAVE COURT SCHEDULE
  // POST /api/club/court
  //
  // Backend handles both:
  // - add new court
  // - update existing court
  // ==========================================================

  Future<CourtBookingResponse> saveCourt({required Map<String, dynamic> body}) async {
    final response = await networkClient.post<CourtBookingResponse>(
      ApiEndpoints.createClubCourtUrl(),
      body: body,
      requiresAuth: true,
      fromJson: (json) => CourtBookingResponse.fromJson(json as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // CHECK COURT BOOKING BEFORE SAVE / UPDATE
  // POST /api/check-court-booking
  // ==========================================================

  Future<CheckCourtBookingResponse> checkCourtBooking(
    CheckCourtBookingRequest request,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.checkCourtBookingUrl(),
      requiresAuth: true,
      body: request.toJson(),
      fromJson: null,
    );

    if (response.success && response.hasData) {
      return CheckCourtBookingResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // GET LAST BOOKING DATE BEFORE COURT DELETE
  // GET /api/court-end-date/{courtId}
  // ==========================================================

  Future<CourtEndDateResponse> getCourtEndDate({required int courtId}) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.courtEndDateUrl(courtId),
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      return CourtEndDateResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // DELETE COURT
  // DELETE /api/club/court/{courtId}
  // Body: { "last_date": "YYYY-MM-DD" }
  // ==========================================================

  Future<DeleteCourtResponse> deleteCourt({
    required int courtId,
    required String lastDate,
  }) async {
    final response = await networkClient.delete<Map<String, dynamic>>(
      ApiEndpoints.deleteCourtUrl(courtId),
      requiresAuth: true,
      body: {'last_date': lastDate},
      fromJson: null,
    );

    if (response.success && response.hasData) {
      return DeleteCourtResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // VALIDATE SCHEDULE BEFORE DELETE
  // GET /api/club/court/schedule-validation
  // Params: { "court_id": 51, "slot_start_date": "2026-03-31" }
  // ==========================================================

  Future<ScheduleValidationResponse> validateScheduleDelete({
    required int courtId,
    required String slotStartDate,
  }) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.scheduleValidationUrl(),
      requiresAuth: true,
      queryParameters: {'court_id': '$courtId', 'slot_start_date': slotStartDate},
    );

    if (response.hasData) {
      return ScheduleValidationResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // DELETE SCHEDULE
  // POST /api/club/court/schedule-delete
  // Body: { "court_id": 32, "slot_start_date": "2026-04-25", "slot_end_date": "2026-05-31" }
  // ==========================================================

  Future<DeleteCourtScheduleResponse> deleteCourtSchedule({
    required int courtId,
    required String slotStartDate,
    required String slotEndDate,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.deleteCourtScheduleUrl(),
      requiresAuth: true,
      body: {
        'court_id': courtId,
        'slot_start_date': slotStartDate,
        'slot_end_date': slotEndDate,
      },
      fromJson: null,
    );

    if (response.success && response.hasData) {
      return DeleteCourtScheduleResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // UPLOAD COURT IMAGES
  // POST multipart /api/club/courts/upload-image
  // ==========================================================

  Future<CourtImageUploadResponse> uploadCourtImages({
    required List<CourtImageUploadItem> schedules,
  }) async {
    final fields = <String, String>{};
    final files = <String, File>{};

    for (int i = 0; i < schedules.length; i++) {
      final item = schedules[i];

      fields['schedules[$i][court_id]'] = item.courtId.toString();
      files['schedules[$i][court_img]'] = item.imageFile;
    }

    final response = await networkClient.postMultipart<Map<String, dynamic>>(
      ApiEndpoints.uploadCourtImageUrl(),
      requiresAuth: true,
      fields: fields,
      files: files,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      return CourtImageUploadResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  // ==========================================================
  // GET COURT SHOW BY ID
  // GET /api/club/courts/show/{scheduleId}
  // ==========================================================

  Future<CourtShowByIdResponse> getCourtShowById(
    int scheduleId, {
    String? date,
    String? action,
    int? pageMonth,
  }) async {
    final queryParams = <String, String>{
      if (date != null && date.trim().isNotEmpty) 'date': date.trim(),
      'action': action ?? 'prev',
      'page_month': (pageMonth ?? 0).toString(),
    };

    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getCourtShowByIdUrl(scheduleId),
      queryParameters: queryParams,
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      return CourtShowByIdResponse.fromJson(response.dataOrThrow, selectedDate: date);
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }

  /////// UNUSED IN COURT MODULE
  // ==========================================================
  // GET BRANCHES FROM CLUB COURTS RESPONSE
  // ==========================================================

  Future<List<Branch>> getBranches({required CourtsFilter filter}) async {
    final response = await _fetch(filter);
    return response.data;
  }

  // ==========================================================
  // GET SPORTS FROM CLUB COURTS RESPONSE
  // ==========================================================

  Future<List<SportCourtResponse>> getSports({required CourtsFilter filter}) async {
    final response = await _fetch(filter);

    return response.data.expand((branch) => branch.sports).toList();
  }

  // ==========================================================
  // GET SCHEDULES FROM CLUB COURTS RESPONSE
  // ==========================================================

  Future<List<Schedule>> getSchedules({required CourtsFilter filter}) async {
    final response = await _fetch(filter);

    return response.data
        .expand((branch) => branch.sports)
        .expand((sport) => sport.courts)
        .toList();
  }
}

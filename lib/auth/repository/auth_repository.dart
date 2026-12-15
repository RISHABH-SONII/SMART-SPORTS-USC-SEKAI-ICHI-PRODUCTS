import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/common/models/api_response.dart';

import '../../common/models/club_item.dart';
import '../../common/repository/base_repository.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/services/storage_service.dart';

/// Authentication repository for handling all auth-related API calls
class AuthRepository extends BaseRepository {
  static SportsListResponse? _cachedSportsList;
  static PhoneCodeResponse? _cachedPhoneCodes;
  static Future<PhoneCodeResponse>? _phoneCodesFuture;
  static List<TimeZoneItem>? _cachedTimeZones;
  static Future<List<TimeZoneItem>>? _timeZonesFuture;
  static ClubDaysListResponse? _cachedClubDays;
  static List<ClubItem>? _cachedClubsList;
  static List<DistanceUnit>? _cachedDistanceUnits;

  /// Sign in user
  /// Returns SignInResponse with access_token and user profile
  Future<SignInResponse> signIn(SignInRequest request) async {
    final response = await networkClient.post<SignInResponse>(
      ApiEndpoints.getSignInUrl(),
      body: request.toJson(),
      requiresAuth: false,
      fromJson: (data) => SignInResponse.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      // Save token automatically via NetworkClient (using access_token)
      await networkClient.saveAuthToken(response.dataOrThrow.accessToken);
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Check login credentials without saving auth token or creating session
  Future<SignInResponse> checkLoginCredentials(SignInRequest request) async {
    final response = await networkClient.post<SignInResponse>(
      ApiEndpoints.getSignInUrl(),
      body: request.toJson(),
      requiresAuth: false,
      fromJson: (data) => SignInResponse.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Sign up user
  /// Returns SignUpResponse with access_token and user profile
  Future<SignUpResponse> signUp(SignUpRequest request) async {
    final response = await networkClient.post<SignUpResponse>(
      ApiEndpoints.getSignUpUrl(),
      body: request.toJson(),
      requiresAuth: false,
      fromJson: (data) => SignUpResponse.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      // Save token automatically via NetworkClient (using access_token)
      await networkClient.saveAuthToken(response.dataOrThrow.accessToken);
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  Future<StoreFCM> storeFCM(StoreFCMRequest request) async {
    final response = await networkClient.post<StoreFCM>(
      ApiEndpoints.getStoreFCMUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) => StoreFCM.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Send OTP to email
  /// Returns SendOtpResponse with success status and message
  Future<SendOtpResponse> sendOtp(String email) async {
    final request = SendOtpRequest(email: email);
    final response = await networkClient.post<SendOtpResponse>(
      ApiEndpoints.getSendOtpUrl(),
      body: request.toJson(),
      requiresAuth: false,
      fromJson: (data) =>
          SendOtpResponse.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Verify OTP
  /// Returns VerifyOtpResponse with verification status
  Future<VerifyOtpResponse> verifyOtp(String email, String otp) async {
    final request = VerifyOtpRequest(email: email, otp: otp);
    final response = await networkClient.post<VerifyOtpResponse>(
      ApiEndpoints.getVerifyOtpUrl(),
      body: request.toJson(),
      requiresAuth: false,
      fromJson: (data) =>
          VerifyOtpResponse.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Check if email is verified
  /// Returns CheckEmailVerificationResponse with verification status
  Future<CheckEmailVerificationResponse> checkEmailVerification(
    String email,
  ) async {
    final request = CheckEmailVerificationRequest(email: email);
    final response = await networkClient.post<CheckEmailVerificationResponse>(
      ApiEndpoints.getCheckEmailVerificationUrl(),
      body: request.toJson(),
      requiresAuth: false,
      fromJson: (data) =>
          CheckEmailVerificationResponse.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Forgot password - send reset link
  /// Returns ForgotPasswordResponse with success status, message, and token
  Future<ForgotPasswordResponse> forgotPassword(String email) async {
    final request = ForgotPasswordRequest(email: email);
    final response = await networkClient.post<ForgotPasswordResponse>(
      ApiEndpoints.getForgotPasswordUrl(),
      body: request.toJson(),
      requiresAuth: false,
      fromJson: (data) =>
          ForgotPasswordResponse.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Reset password with token
  Future<void> resetPassword({
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getResetPasswordUrl(),
      body: {
        'token': token,
        'password': newPassword,
        'password_confirmation': confirmPassword,
      },
      requiresAuth: false,
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Change password (requires authentication)
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getChangePasswordUrl(),
      body: {'old_password': currentPassword, 'new_password': newPassword},
      requiresAuth: true,
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Update profile (requires authentication)
  Future<UserProfile> updateProfile(UpdateProfileRequest request) async {
    final body = Map<String, dynamic>.from(request.toJson());
    if (request.extraPayload != null && request.extraPayload!.isNotEmpty) {
      body.addAll(request.extraPayload!);
    }

    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getUpdateProfileUrl(),
      body: body,
      requiresAuth: true,
      fromJson: (data) => data is Map<String, dynamic> ? data : <String, dynamic>{},
    );

    if (response.success) {
      final responseData = response.data;
      if (responseData != null &&
          responseData.containsKey('data') &&
          responseData['data'] is Map<String, dynamic>) {
        final inner = Map<String, dynamic>.from(responseData['data'] as Map);
        if (!inner.containsKey('id')) inner['id'] = 0;
        return UserProfile.fromJson(inner);
      }
      return UserProfile.fromJson(<String, dynamic>{
        'id': 0,
        'name': '${request.firstname} ${request.lastname}'.trim(),
        'email': '',
        'role': request.role,
        'firstname': request.firstname,
        'lastname': request.lastname,
        'address_line_1': request.addressLine1,
        'address_line_2': request.addressLine2,
        'city': request.city,
        'state': request.state,
        'zip_code': request.zipCode,
        'country': request.country,
        'mobile_phone': request.mobilePhone,
        'mobile_phone_ext': request.mobilePhoneExt,
        'company_name': request.companyName,
        'designation': request.designation,
        'department': request.department,
        'office_phone': request.officePhone,
        'fax_number': request.faxNumber,
        'company_website': request.companyWebsite,
        'sports_names': request.sportsNames,
        'time_zone': request.timeZone,
      });
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Upload profile image
  /// Returns success response with image_url key in data if available
  Future<Map<String, dynamic>> uploadProfileImage(File imageFile) async {
    final files = {'company_logo': imageFile};

    final response = await networkClient.postMultipart<Map<String, dynamic>>(
      ApiEndpoints.getUploadImageUrl(),
      files: files,
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Remove profile image
  /// Returns success response
  Future<Map<String, dynamic>> removeProfileImage() async {
    final response = await networkClient.delete<Map<String, dynamic>>(
      ApiEndpoints.getRemoveProfileImageUrl(),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Remove bank passbook image from profile bank details
  /// Returns true when server removal succeeds
  Future<bool> removeBankPassbook() async {
    try {
      final response = await networkClient.delete<Map<String, dynamic>>(
        ApiEndpoints.getRemoveBankPassbookUrl(),
        requiresAuth: true,
        fromJson: (data) =>
            data is Map<String, dynamic> ? data : <String, dynamic>{},
      );

      return response.success;
    } catch (e) {
      if (e is ApiException &&
          (e.statusCode == 404 ||
              e.message.toLowerCase().contains('not found'))) {
        // If bank details or passbook are not found on the server (404),
        // treat it as successful removal as passbook does not exist on server.
        return true;
      }
      return false;
    }
  }

  /// Remove user device (FCM token / device association)
  Future<void> removeUserDevice({
    required String userId,
    required String deviceId,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getRemoveFCMUrl(),
      body: {'user_id': userId, 'device_id': deviceId},
      requiresAuth: true,
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Get active FCM tokens for a user
  Future<List<String>> getActiveTokens(int userId) async {
    final response = await networkClient.get<List<dynamic>>(
      ApiEndpoints.getActiveTokensUrl(userId),
      requiresAuth: true,
      fromJson: (data) {
        if (data is Map<String, dynamic> && data['data'] is List) {
          return data['data'] as List<dynamic>;
        }
        return <dynamic>[];
      },
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow.map((e) => e.toString()).toList();
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Logout user
  Future<void> logout() async {
    try {
      // Get userId from StorageService before logout
      final userId = await StorageService().getString('user_id');

      // Get deviceId
      final deviceInfo = DeviceInfoPlugin();
      String deviceId = 'unknown_device';
      try {
        if (Platform.isAndroid) {
          final androidInfo = await deviceInfo.androidInfo;
          deviceId = androidInfo.id;
        } else if (Platform.isIOS) {
          final iosInfo = await deviceInfo.iosInfo;
          deviceId = iosInfo.identifierForVendor ?? 'ios_device';
        }
      } catch (e) {
        debugPrint('Error getting device info during logout: $e');
      }

      final response = await networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getLogoutUrl(),
        requiresAuth: true,
      );

      // On logout success, call removeUserDevice
      if (response.success && userId != null && userId.isNotEmpty) {
        try {
          await removeUserDevice(userId: userId, deviceId: deviceId);
        } catch (e) {
          debugPrint('Failed to remove user device on logout success: $e');
        }
      }
    } finally {
      // Always clear token even if API call fails
      await networkClient.clearAuthToken();
    }
  }

  /// Get user profile
  /// API returns { "success": true, "data": { ...profile } } — parse inner "data" object
  Future<UserProfile> getProfile(int userId) async {
    return await handleResponse(
      networkClient.get<UserProfile>(
        ApiEndpoints.getProfileUrl(userId),
        fromJson: (data) {
          final body = data as Map<String, dynamic>;
          final inner = body['data'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(body['data'] as Map)
              : <String, dynamic>{};
          if (!inner.containsKey('id')) inner['id'] = userId;
          return UserProfile.fromJson(inner);
        },
      ),
    );
  }

  /// Refresh authentication token
  Future<void> refreshToken() async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getRefreshTokenUrl(),
      body: {},
      requiresAuth: false,
    );

    if (response.success && response.data != null) {
      final token = response.data!['token'] as String?;
      if (token != null && token.isNotEmpty) {
        await networkClient.saveAuthToken(token);
      } else {
        throw ApiException(
          message: 'Token not found in refresh response',
          statusCode: response.statusCode ?? 0,
        );
      }
    } else {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Corporate signup
  /// Returns success response
  Future<Map<String, dynamic>> corporateSignup(
    CorporateSignupRequest request,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getCorporateSignupUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Coach signup
  /// Returns success response
  Future<Map<String, dynamic>> coachSignup(CoachSignupRequest request) async {
    final body = Map<String, dynamic>.from(request.toJson());
    if (request.extraPayload != null && request.extraPayload!.isNotEmpty) {
      body.addAll(request.extraPayload!);
    }

    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getCoachSignupUrl(),
      body: body,
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Upload coach experience level
  /// Returns success response
  Future<Map<String, dynamic>> uploadCoachExperienceLevel({
    required String expLevelName,
    required File certificateFile,
  }) async {
    final fields = {'exp_level_name': expLevelName};
    final files = {'certificate_filepath': certificateFile};

    final response = await networkClient.postMultipart<Map<String, dynamic>>(
      ApiEndpoints.getCoachExperienceLevelSignupUrl(),
      fields: fields,
      files: files,
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Club signup (Step 1)
  /// Returns response (Map with success, club_id, etc.)
  Future<Map<String, dynamic>> clubSignup(ClubSignupRequest request) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getClubSignupUrl(), // Step 1
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Club Branch signup (Step 2)
  /// Create additional branches
  /// Upload an image for a specific club branch.
  /// POST /api/upload-club-branch-image (multipart/form-data)
  /// Fields: club_branch_id, club_branch_image (file)
  Future<void> uploadClubBranchImage({
    required int branchId,
    required File imageFile,
  }) async {
    await networkClient.postMultipart<Map<String, dynamic>>(
      ApiEndpoints.getUploadClubBranchImageUrl(),
      fields: {'club_branch_id': branchId.toString()},
      files: {'club_branch_image': imageFile},
      requiresAuth: true,
      fromJson: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<Map<String, dynamic>> clubBranchSignup(
    ClubSignupStep2Request request,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getClubSignupStep2Url(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success) {
      return response.data ?? {};
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Freelancer signup
  /// Returns FreelancerSignupResponse with freelancer_id
  Future<FreelancerSignupResponse> freelancerSignup(
    FreelancerSignupRequest request,
  ) async {
    final response = await networkClient.post<FreelancerSignupResponse>(
      ApiEndpoints.getFreelancerSignupUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) =>
          FreelancerSignupResponse.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Merchandizer signup (Step 1)
  /// Returns MerchandizerSignupResponse with merchandizer_id
  Future<MerchandizerSignupResponse> merchandizerSignup(
    MerchandizerSignupRequest request,
  ) async {
    final response = await networkClient.post<MerchandizerSignupResponse>(
      ApiEndpoints.getMerchandizerSignupUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) =>
          MerchandizerSignupResponse.fromJson(data as Map<String, dynamic>),
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Merchandizer branch signup (Step 2)
  /// Returns MerchandizerBranchSignupResponse with branch data
  Future<MerchandizerBranchSignupResponse> merchandizerBranchSignup(
    MerchandizerBranchSignupRequest request,
  ) async {
    final response = await networkClient.post<List<dynamic>>(
      ApiEndpoints.getMerchandizerBranchSignupUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) {
        if (data is! Map<String, dynamic>) return <dynamic>[];
        final list = data['data'];
        return list is List<dynamic> ? list : <dynamic>[];
      },
    );

    if (response.success && response.hasData) {
      // API returns response with data array, so we handle it specially
      final dataList = response.dataOrThrow;
      final branches = dataList
          .map(
            (item) =>
                MerchandizerBranchData.fromJson(item as Map<String, dynamic>),
          )
          .toList();

      return MerchandizerBranchSignupResponse(
        success: true,
        message: response.message,
        data: branches,
      );
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get paid services list for a user role
  /// Returns PaidServicesResponse with list of paid services
  /// API returns { "data": [...], "success": true, "message": "..." } — fromJson must extract the "data" array
  Future<PaidServicesResponse> getPaidServicesList(String userRole) async {
    final response = await networkClient.get<List<dynamic>>(
      ApiEndpoints.getPaidServicesListUrl(userRole: userRole),
      requiresAuth: true,
      fromJson: (data) {
        final body = data as Map<String, dynamic>;
        final dataList = body['data'];
        return dataList is List<dynamic> ? dataList : <dynamic>[];
      },
    );

    if (response.success && response.hasData) {
      final dataList = response.dataOrThrow;
      final services = dataList
          .map((item) => PaidService.fromJson(item as Map<String, dynamic>))
          .toList();

      return PaidServicesResponse(
        success: true,
        message: response.message,
        data: services,
      );
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get all clubs list
  /// Returns ClubListResponse with list of clubs
  Future<ClubListResponse> getAllClubList() async {
    final response = await networkClient.get<List<dynamic>>(
      ApiEndpoints.getAllClubListUrl(),
      requiresAuth: true,
      fromJson: (data) {
        if (data is! Map<String, dynamic>) return <dynamic>[];
        final list = data['data'];
        return list is List<dynamic> ? list : <dynamic>[];
      },
    );

    if (response.success && response.hasData) {
      final dataList = response.dataOrThrow;
      final clubs = <Club>[];
      for (final item in dataList) {
        if (item is Map<String, dynamic>) {
          try {
            final club = Club.fromJson(item);
            if (club.clubName.isNotEmpty) {
              clubs.add(club);
            }
          } catch (_) {
            // Skip invalid or unparseable club records
          }
        }
      }

      return ClubListResponse(
        success: true,
        message: response.message,
        data: clubs,
      );
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Fetch member's preferred club IDs saved during signup/role selection.
  /// GET /api/signup-members-club-list/{userId}
  Future<List<int>> getSignupMembersClubList(int userId) async {
    try {
      final response = await networkClient.get<List<int>>(
        ApiEndpoints.getSignupMembersClubListUrl(userId),
        requiresAuth: true,
        fromJson: (data) {
          debugPrint('[getSignupMembersClubList] raw response: $data');
          dynamic rawNode = data is Map<String, dynamic>
              ? (data['data'] ??
                    data['clubs'] ??
                    data['club_ids'] ??
                    data['preferred_club'] ??
                    data['preferred_clubs'])
              : data;
          if (rawNode is Map) {
            rawNode =
                rawNode['data'] ??
                rawNode['clubs'] ??
                rawNode['club_ids'] ??
                rawNode['preferred_club'] ??
                rawNode['preferred_clubs'] ??
                rawNode.values.firstWhere(
                  (v) => v is List,
                  orElse: () => null,
                );
          }
          if (rawNode is String && rawNode.trim().isNotEmpty) {
            return rawNode
                .split(',')
                .map((s) => int.tryParse(s.trim()))
                .whereType<int>()
                .toList();
          }
          if (rawNode is! List) return <int>[];
          final ids = <int>[];
          for (final item in rawNode) {
            if (item is num) {
              ids.add(item.toInt());
            } else if (item is String) {
              final parsed = int.tryParse(item.trim());
              if (parsed != null) ids.add(parsed);
            } else if (item is Map) {
              final rawId =
                  item['club_id'] ??
                  item['branch_id'] ??
                  item['id'] ??
                  (item['club'] is Map ? item['club']['id'] : null) ??
                  (item['branch'] is Map ? item['branch']['id'] : null);
              if (rawId is num) {
                ids.add(rawId.toInt());
              } else if (rawId != null) {
                final parsed = int.tryParse(rawId.toString().trim());
                if (parsed != null) ids.add(parsed);
              }
            }
          }
          debugPrint('[getSignupMembersClubList] parsed ids: $ids');
          return ids;
        },
      );
      if (response.success && response.hasData) {
        return response.dataOrThrow;
      }
    } catch (e) {
      debugPrint('[getSignupMembersClubList] error: $e');
    }
    return <int>[];
  }

  /// Get coach's clubs (for Access Clubs in coach membership).
  /// Returns list of CoachClubItem (id, userId, clubId, sportType).
  Future<List<CoachClubItem>> getCoachClubs(int coachId) async {
    final response = await networkClient.get<List<dynamic>>(
      ApiEndpoints.getGetAllCoachClubsUrl(coachId),
      requiresAuth: true,
      fromJson: (data) {
        if (data is! Map<String, dynamic>) return <dynamic>[];
        final list = data['data'];
        return list is List<dynamic> ? list : <dynamic>[];
      },
    );

    if (response.success && response.hasData) {
      final dataList = response.dataOrThrow;
      return dataList
          .map((item) => CoachClubItem.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Delete a coach club association (id from getCoachClubs data).
  Future<void> deleteCoachClub(int id) async {
    final response = await networkClient.delete<Map<String, dynamic>>(
      ApiEndpoints.getDeleteCoachClubUrl(id),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Get merchandizer branch list
  /// Returns MerchandizerBranchListResponse with list of branches
  Future<MerchandizerBranchListResponse> getMerchandizerBranchList(
    int merchandizerId,
  ) async {
    final response = await networkClient.get<List<dynamic>>(
      ApiEndpoints.getMerchandizerBranchListUrl(merchandizerId),
      requiresAuth: true,
      fromJson: (data) {
        if (data is! Map<String, dynamic>) return <dynamic>[];
        final list = data['data'];
        return list is List<dynamic> ? list : <dynamic>[];
      },
    );

    if (response.success && response.hasData) {
      final dataList = response.dataOrThrow;
      final branches = dataList
          .map(
            (item) => MerchandizerBranchListItem.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();

      return MerchandizerBranchListResponse(
        success: true,
        message: response.message,
        data: branches,
      );
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Delete a merchandiser branch (Step 3)
  /// DELETE /api/signup-deleteMerchandizerBranch/{branchId}
  Future<void> deleteMerchandizerBranch(int branchId) async {
    final response = await networkClient.delete<Map<String, dynamic>>(
      ApiEndpoints.getDeleteMerchandizerBranchUrl(branchId),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Remove merchandiser branch(es) from subscription (profile flow)
  /// POST /api/remove-merchandizer-branch-by-id
  /// [subscriptionDetailId] is the subscription_detail id for the Branches paid service.
  /// [branchIds] are the branch ids to remove.
  Future<void> removeMerchandizerBranchById({
    required int subscriptionDetailId,
    required List<int> branchIds,
  }) async {
    if (branchIds.isEmpty) return;
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getRemoveMerchandizerBranchByIdUrl(),
      body: {
        'subscription_detail_id': subscriptionDetailId.toString(),
        'branch_ids': branchIds,
      },
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Remove club branch(es) from subscription (profile flow)
  /// POST /api/remove-club-branch-by-id
  /// [subscriptionDetailId] is the subscription_detail id for the Branches paid service.
  /// [branchIds] are the branch ids to remove.
  Future<void> removeClubBranchById({
    required int subscriptionDetailId,
    required List<int> branchIds,
  }) async {
    if (branchIds.isEmpty) return;
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getRemoveClubBranchByIdUrl(),
      body: {
        'subscription_detail_id': subscriptionDetailId.toString(),
        'branch_ids': branchIds,
      },
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Get sports list
  /// Returns SportsListResponse with list of sports
  Future<SportsListResponse> getSportsList({
    String? orderBy,
    String? sportsName,
    int? isActive,
  }) async {
    final isDefaultQuery =
        orderBy == null &&
        sportsName == null &&
        (isActive == null || isActive == 1);
    if (isDefaultQuery && _cachedSportsList != null) {
      return _cachedSportsList!;
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getSportsListUrl(
        orderBy: orderBy,
        sportsName: sportsName,
        isActive: isActive,
      ),
      requiresAuth: false, // API should be public for registration
      fromJson: null, // Get full response to parse manually
    );

    if (response.success && response.hasData) {
      final fullResponse = response.dataOrThrow;
      final result = SportsListResponse.fromJson(fullResponse);
      if (isDefaultQuery) {
        _cachedSportsList = result;
      }
      return result;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Search cities by name
  /// Returns CitySearchResponse with list of matching cities
  Future<CitySearchResponse> searchCities(String search) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getCitySearchUrl(search),
      requiresAuth: false,
      fromJson: null, // Get full response to parse manually
    );

    if (response.success && response.hasData) {
      final fullResponse = response.dataOrThrow;
      return CitySearchResponse.fromJson(fullResponse);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get city details (state and country) by city ID
  /// Returns CityDetailsResponse with state and country information
  Future<CityDetailsResponse> getCityDetails(int cityId) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getCountryStateByCityUrl(cityId),
      requiresAuth: false,
      fromJson: null, // Get full response to parse manually
    );

    if (response.success && response.hasData) {
      final fullResponse = response.dataOrThrow;
      return CityDetailsResponse.fromJson(fullResponse);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Search corporates by employer name
  /// Returns CorporateListResponse with matching employers
  Future<CorporateListResponse> searchCorporates(String query) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getCorporateListUrl(query),
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      return CorporateListResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get phone codes list
  /// Returns PhoneCodeResponse with list of phone codes
  /// API returns a Map (e.g. { "data": [...], "success": true, "message": "..." })
  Future<PhoneCodeResponse> getPhoneCodes() async {
    if (_cachedPhoneCodes != null && _cachedPhoneCodes!.data.isNotEmpty) {
      return _cachedPhoneCodes!;
    }
    if (_phoneCodesFuture != null) {
      return _phoneCodesFuture!;
    }

    _phoneCodesFuture = _fetchPhoneCodes();
    try {
      final res = await _phoneCodesFuture!;
      _cachedPhoneCodes = res;
      return res;
    } catch (e) {
      _phoneCodesFuture = null;
      rethrow;
    }
  }

  Future<PhoneCodeResponse> _fetchPhoneCodes() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getPhoneCodeUrl(),
      requiresAuth: true,
      fromJson: null, // Get full response to parse manually
    );

    if (response.success && response.hasData) {
      final fullResponse = response.dataOrThrow;
      // API may return { data: [...], success?, message? } or full wrapper
      if (fullResponse['data'] is List) {
        final list = fullResponse['data'] as List<dynamic>;
        final phoneCodes = list
            .map((item) => PhoneCode.fromJson(item as Map<String, dynamic>))
            .toList();
        return PhoneCodeResponse(
          success: fullResponse['success'] as bool? ?? true,
          message: fullResponse['message'] as String? ?? 'Success',
          data: phoneCodes,
        );
      }
      return PhoneCodeResponse.fromJson(fullResponse);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get time zones list from GET /api/time-zone
  /// API returns { "success": true, "message": "...", "data": [ { "id", "time_zone", "display_name", "current_utc_offset" }, ... ] }
  Future<List<TimeZoneItem>> getTimeZones() async {
    if (_cachedTimeZones != null && _cachedTimeZones!.isNotEmpty) {
      return _cachedTimeZones!;
    }
    if (_timeZonesFuture != null) {
      return _timeZonesFuture!;
    }

    _timeZonesFuture = _fetchTimeZones();
    try {
      final res = await _timeZonesFuture!;
      _cachedTimeZones = res;
      return res;
    } catch (e) {
      _timeZonesFuture = null;
      rethrow;
    }
  }

  Future<List<TimeZoneItem>> _fetchTimeZones() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getTimeZoneUrl(),
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      final fullResponse = response.dataOrThrow;
      if (fullResponse['data'] is List) {
        final list = fullResponse['data'] as List<dynamic>;
        _cachedTimeZones = list
            .map((item) => TimeZoneItem.fromJson(item as Map<String, dynamic>))
            .toList();
        return _cachedTimeZones!;
      }
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get coach experience levels list
  /// Returns CoachExperienceLevelListResponse with paginated experience levels data
  Future<CoachExperienceLevelListResponse> getCoachExperienceLevels({
    int? perPage,
    String? orderBy,
    String? commonSearch,
    String? name,
    int? isActive,
    int? page,
  }) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getMstCoachExperienceLevelUrl(
        perPage: perPage,
        orderBy: orderBy,
        commonSearch: commonSearch,
        name: name,
        isActive: isActive,
        page: page,
      ),
      // In our Coach registration flow, this screen is reached after sign-up and
      // uses the freshly issued token. The backend currently responds 401 without
      // Authorization, so we must attach the bearer token here.
      requiresAuth: true,
      fromJson: null, // Get full response to parse manually
    );

    if (response.success && response.hasData) {
      final fullResponse = response.dataOrThrow;
      return CoachExperienceLevelListResponse.fromJson(fullResponse);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get coach associated clubs + related details (profile screen)
  /// Uses: GET /api/profile/associated-clubs
  Future<Map<String, dynamic>> getAssociatedClubs() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getAssociatedClubsUrl(),
      requiresAuth: true,
      fromJson: null, // get full response
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Update coach associated clubs + related details (profile screen)
  /// Uses: POST /api/profile/associated-clubs (multipart/form-data)
  Future<Map<String, dynamic>> updateAssociatedClubs(
    Map<String, dynamic> body,
  ) async {
    final fields = _buildMultipartFields(body);

    final response = await networkClient.postMultipart<Map<String, dynamic>>(
      ApiEndpoints.getAssociatedClubsUrl(),
      fields: fields,
      requiresAuth: true,
      fromJson: null, // get full response
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Block coach availability
  /// Uses: POST /api/coach-availability/block (application/json)
  Future<Map<String, dynamic>> blockCoachAvailability({
    required String slotDate,
    required List<Map<String, String>> blocks,
    required String reason,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getCoachAvailabilityBlockUrl(),
      body: {
        'slot_date': slotDate,
        'blocks': blocks,
        'reason': reason,
      },
      requiresAuth: true,
      fromJson: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get coach availability blocks
  /// Uses: GET /api/coach-availability/blocks
  Future<Map<String, dynamic>> getCoachAvailabilityBlocks({
    String? fromDate,
    String? toDate,
    int? perPage,
  }) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getCoachAvailabilityBlocksUrl(
        fromDate: fromDate,
        toDate: toDate,
        perPage: perPage,
      ),
      requiresAuth: true,
      fromJson: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Unblock coach availability
  /// Uses: POST /api/coach-availability/unblock (application/json)
  Future<Map<String, dynamic>> unblockCoachAvailability({
    required int blockId,
    required String slotDate,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getCoachAvailabilityUnblockUrl(),
      body: {
        'block_id': blockId,
        'slot_date': slotDate,
      },
      requiresAuth: true,
      fromJson: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  Map<String, String> _buildMultipartFields(
    Map<String, dynamic> data, [
    String prefix = '',
  ]) {
    final fields = <String, String>{};
    data.forEach((key, value) {
      if (value == null) return;
      final fullKey = prefix.isEmpty ? key : '$prefix[$key]';
      if (value is Map<String, dynamic>) {
        fields.addAll(_buildMultipartFields(value, fullKey));
      } else if (value is Map) {
        fields.addAll(
          _buildMultipartFields(Map<String, dynamic>.from(value), fullKey),
        );
      } else if (value is List) {
        for (var i = 0; i < value.length; i++) {
          final item = value[i];
          final listKey = '$fullKey[$i]';
          if (item is Map<String, dynamic>) {
            fields.addAll(_buildMultipartFields(item, listKey));
          } else if (item is Map) {
            fields.addAll(
              _buildMultipartFields(Map<String, dynamic>.from(item), listKey),
            );
          } else if (item != null) {
            fields[listKey] = item.toString();
          }
        }
      } else {
        fields[fullKey] = value.toString();
      }
    });
    return fields;
  }

  /// Get club days list
  /// Returns ClubDaysListResponse with paginated club days data
  Future<ClubDaysListResponse> getClubDays({
    int? perPage,
    String? orderBy,
    String? commonSearch,
    String? name,
    int? isActive,
    int? page,
  }) async {
    final isDefaultQuery =
        perPage == 1000 && commonSearch == null && name == null;
    if (isDefaultQuery && _cachedClubDays != null) {
      return _cachedClubDays!;
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getMstClubDaysUrl(
        perPage: perPage,
        orderBy: orderBy,
        commonSearch: commonSearch,
        name: name,
        isActive: isActive,
        page: page,
      ),
      // Coach registration reaches this screen after sign-up and needs the token.
      // Backend currently responds 401 without Authorization.
      requiresAuth: true,
      fromJson: null, // Get full response to parse manually
    );

    if (response.success && response.hasData) {
      final fullResponse = response.dataOrThrow;
      final result = ClubDaysListResponse.fromJson(fullResponse);
      if (isDefaultQuery) {
        _cachedClubDays = result;
      }
      return result;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Save optional paid services
  /// Returns SaveOptionalPaidServicesResponse
  Future<SaveOptionalPaidServicesResponse> saveOptionalPaidServices(
    SaveOptionalPaidServicesRequest request,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getSaveOptionalPaidServicesUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success) {
      final responseData = response.dataOrThrow;
      return SaveOptionalPaidServicesResponse.fromJson(responseData);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Create Stripe SetupIntent
  /// Returns StripeSetupIntentResponse with clientSecret for card collection
  /// No request fields required - empty body
  Future<StripeSetupIntentResponse> createStripeSetupIntent() async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getStripeCreateSetupIntentUrl(),
      body: {}, // Empty body - no request fields required
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success && response.hasData) {
      final responseData = response.dataOrThrow;
      return StripeSetupIntentResponse.fromJson(responseData);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Store Payment Method against Stripe Customer
  /// Calls {{base_url}}/api/stripe/store-payment-method
  Future<StripeStorePaymentMethodResponse> storePaymentMethod(
    StripeStorePaymentMethodRequest request,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getStripeStorePaymentMethodUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success && response.hasData) {
      final responseData = response.dataOrThrow;
      return StripeStorePaymentMethodResponse.fromJson(responseData);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Create Stripe Subscription with payment method
  /// Returns StripeCreateSubscriptionResponse with subscription status
  Future<StripeCreateSubscriptionResponse> createStripeSubscription(
    StripeCreateSubscriptionRequest request,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getStripeCreateSubscriptionUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success) {
      final responseData = response.dataOrThrow;
      return StripeCreateSubscriptionResponse.fromJson(responseData);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Save payment information after successful payment
  /// Supports multipart/form-data for file uploads (Bank Transfer receipts)
  /// Set [validate] to false when calling from profile (e.g. after increase user count
  /// with changes_applicable_from_today Yes) with only subscription_id and payment_method.
  Future<Map<String, dynamic>> savePaymentInformation(
    SavePaymentInformationRequest request, {
    bool validate = true,
  }) async {
    if (validate) request.validate();

    final fields = request.toFormFields();
    final files = <String, File>{};

    // Add receipt image file if provided (Bank Transfer)
    if (request.paymentReceiptImagePath != null &&
        request.paymentReceiptImagePath!.isNotEmpty) {
      final file = File(request.paymentReceiptImagePath!);
      if (await file.exists()) {
        files['payment_receipt_image'] = file;
      }
    }

    final response = await networkClient.postMultipart<Map<String, dynamic>>(
      ApiEndpoints.getSavePaymentInformationUrl(),
      fields: fields,
      files: files.isNotEmpty ? files : null,
      requiresAuth: true,
      fromJson: (data) {
        if (data is Map<String, dynamic>) {
          return data;
        }
        return <String, dynamic>{};
      },
    );

    if (response.success) {
      return response.dataOrThrow;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get membership age groups
  /// Returns MstMembershipAgeGroupListResponse with paginated data
  Future<MstMembershipAgeGroupListResponse> getMembershipAgeGroups({
    int? perPage,
    String? orderBy,
    String? commonSearch,
    String? name,
    int? isActive,
    int? page,
  }) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getMstMembershipAgeGroupUrl(
        perPage: perPage,
        orderBy: orderBy,
        commonSearch: commonSearch,
        name: name,
        isActive: isActive,
        page: page,
      ),
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      final fullResponse = response.dataOrThrow;
      return MstMembershipAgeGroupListResponse.fromJson(fullResponse);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get all clubs (for member registration club selection)
  Future<List<ClubItem>> getClubsList() async {
    if (_cachedClubsList != null && _cachedClubsList!.isNotEmpty) {
      return _cachedClubsList!;
    }

    final response = await networkClient.get<List<dynamic>>(
      ApiEndpoints.getAllClubListUrl(),
      requiresAuth: true,
      fromJson: (data) {
        debugPrint('[getClubsList] raw response type: ${data.runtimeType}');
        debugPrint('[getClubsList] raw response: $data');
        if (data is! Map<String, dynamic>) return <dynamic>[];
        final raw = data['data'];
        debugPrint(
          '[getClubsList] data[data] type: ${raw.runtimeType}, value: $raw',
        );
        if (raw is List<dynamic>) return raw;
        if (raw is Map<String, dynamic> && raw['data'] is List<dynamic>) {
          return raw['data'] as List<dynamic>;
        }
        return <dynamic>[];
      },
    );
    if (response.success && response.hasData) {
      final list = response.dataOrThrow;
      debugPrint('[getClubsList] parsed ${list.length} items');
      _cachedClubsList = list
          .map((e) => ClubItem.fromJson(e as Map<String, dynamic>))
          .toList();
      return _cachedClubsList!;
    }
    debugPrint(
      '[getClubsList] response not success or no data: success=${response.success}, hasData=${response.hasData}',
    );
    return [];
  }

  /// Get all club branches (for coach registration club selection)
  Future<List<Club>> getAllClubBranchList() async {
    final response = await networkClient.get<List<dynamic>>(
      ApiEndpoints.getAllClubBranchListUrl(),
      requiresAuth: true,
      fromJson: (data) {
        if (data is! Map<String, dynamic>) return <dynamic>[];
        final raw = data['data'];
        if (raw is List<dynamic>) return raw;
        if (raw is Map<String, dynamic> && raw['data'] is List<dynamic>) {
          return raw['data'] as List<dynamic>;
        }
        return <dynamic>[];
      },
    );

    if (response.success && response.hasData) {
      final list = response.dataOrThrow;
      final branches = <Club>[];
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          final rawId = item['id'];
          final rawName = item['club_name']?.toString().trim();
          if (rawId is num && rawName != null && rawName.isNotEmpty) {
            branches.add(Club(id: rawId.toInt(), clubName: rawName));
          }
        }
      }
      return branches;
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get distance units from master data
  Future<List<DistanceUnit>> getDistanceUnits() async {
    if (_cachedDistanceUnits != null && _cachedDistanceUnits!.isNotEmpty) {
      return _cachedDistanceUnits!;
    }

    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getMstDistanceUnitUrl(),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );
    if (response.success && response.hasData) {
      final data = response.dataOrThrow;
      final innerData = data['data'];
      if (innerData is Map<String, dynamic>) {
        final list = innerData['data'] as List<dynamic>? ?? [];
        _cachedDistanceUnits = list
            .map((e) => DistanceUnit.fromJson(e as Map<String, dynamic>))
            .toList();
        return _cachedDistanceUnits!;
      }
    }
    return [];
  }

  /// Signup Member Role (Step 1)
  /// Returns response (Map with success, message)
  Future<Map<String, dynamic>> signupMemberRole(
    MemberRoleSignupRequest request,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getSignupMemberRoleUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) {
        if (data == null) return <String, dynamic>{};
        if (data is Map) return Map<String, dynamic>.from(data);
        return <String, dynamic>{};
      },
    );

    if (response.success) {
      return response.data ?? {};
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Signup Family Member (Step 2)
  /// Returns response (Map with success, message, data of family members)
  Future<Map<String, dynamic>> signupFamilyMember(
    FamilyMemberSignupRequest request,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getSignupFamilyMemberUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) {
        if (data == null) return <String, dynamic>{};
        if (data is Map) return Map<String, dynamic>.from(data);
        return <String, dynamic>{};
      },
    );

    if (response.success) {
      return response.data ?? {};
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Choose Membership Type (Step 3) - Free or Paid
  /// Returns response
  Future<Map<String, dynamic>> chooseMembershipType(
    ChooseMembershipTypeRequest request,
  ) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getSignupChooseMembershipTypeUrl(),
      body: request.toJson(),
      requiresAuth: true,
      fromJson: (data) {
        if (data == null) return <String, dynamic>{};
        if (data is Map) return Map<String, dynamic>.from(data);
        return <String, dynamic>{};
      },
    );

    if (response.success) {
      return response.data ?? {};
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get profile subscriptions
  /// Returns ProfileSubscriptionData with paid and unpaid subscriptions
  /// API returns { "success": true, "data": { paid_subscriptions: [...], unpaid_subscriptions: [...] } }
  Future<ProfileSubscriptionData> getSubscriptions() async {
    final response = await networkClient.get<ProfileSubscriptionData>(
      ApiEndpoints.getSubscriptionsUrl(),
      requiresAuth: true,
      fromJson: (data) {
        if (data == null) return ProfileSubscriptionData();

        if (data is Map) {
          final body = Map<String, dynamic>.from(data);
          // Extract inner "data" object; fallback to full body for backward compatibility
          final inner = body['data'] is Map
              ? Map<String, dynamic>.from(body['data'] as Map)
              : body;
          return ProfileSubscriptionData.fromJson(inner);
        }

        // Defensive: some roles/environments may return an array instead of an object.
        if (data is List) {
          return ProfileSubscriptionData(
            paidSubscriptions: const [],
            unpaidSubscriptions: const [],
            unsupportedFormat: true,
          );
        }

        return ProfileSubscriptionData();
      },
    );

    if (response.success && response.hasData) {
      return response.dataOrThrow;
    }

    return ProfileSubscriptionData();
  }

  /// Remove one or more services from the current user's subscription.
  /// [subscriptionDetailIds] – list of subscription_detail IDs to remove.
  /// Requires auth. See profile-api.md §8.
  Future<void> removeServiceFromSubscription(
    List<int> subscriptionDetailIds,
  ) async {
    if (subscriptionDetailIds.isEmpty) return;

    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getRemoveServiceFromSubscriptionUrl(),
      body: {'subscription_detail_ids': subscriptionDetailIds},
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>? ?? <String, dynamic>{},
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Update (increase) user count for a subscription detail.
  /// Used for club_users, merchandizer_users, freelancer_users, coach_users.
  /// When [changesApplicableFromToday] is "Yes", caller should also call
  /// [savePaymentInformation] after success (profile-api.md §12).
  Future<void> updateIncreaseUserCountFromSubscription({
    required String subscriptionDetailId,
    required int userCount,
    required String changesApplicableFromToday,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getUpdateIncreaseUserCountFromSubscriptionUrl(),
      body: {
        'subscription_detail_id': subscriptionDetailId,
        'user_count': userCount.toString(),
        'changes_applicable_from_today': changesApplicableFromToday,
      },
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>? ?? <String, dynamic>{},
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Update (decrease) user count for a subscription detail (profile-api.md §13).
  Future<void> updateDecreaseUserCountFromSubscription({
    required String subscriptionDetailId,
    required int userCount,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getUpdateDecreaseUserCountFromSubscriptionUrl(),
      body: {
        'subscription_detail_id': subscriptionDetailId,
        'user_count': userCount.toString(),
      },
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>? ?? <String, dynamic>{},
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Update item quantity for a subscription detail (update/remove service flow).
  /// Applies to club_users, merchandizer_users, freelancer_users, coach_users.
  Future<void> updateItemQtyFromSubscription({
    required String subscriptionDetailId,
    required int itemQty,
  }) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.getUpdateItemQtyFromSubscriptionUrl(),
      body: {
        'subscription_detail_id': subscriptionDetailId,
        'item_qty': itemQty.toString(),
      },
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>? ?? <String, dynamic>{},
    );

    if (!response.success) {
      throw ApiException(
        message: response.message,
        statusCode: response.statusCode ?? 0,
      );
    }
  }

  /// Get freelancer company details
  /// Returns a map-like structure for maximum backend compatibility.
  Future<Map<String, dynamic>> getCompanyDetails() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getCompanyDetailsUrl(),
      requiresAuth: true,
      fromJson: (data) {
        if (data == null) return <String, dynamic>{};
        if (data is Map) {
          final map = Map<String, dynamic>.from(data);
          if (map.containsKey('data') && map['data'] is Map) {
            return Map<String, dynamic>.from(map['data'] as Map);
          }
          return map;
        }
        return <String, dynamic>{};
      },
    );

    if (response.success) {
      return response.data ?? {};
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Update freelancer company details
  /// Body shape may vary by role/setup; pass-through keys from UI.
  Future<bool> saveCompanyDetails(Map<String, dynamic> body) async {
    try {
      final response = await networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getCompanyDetailsUrl(),
        requiresAuth: true,
        body: body,
        fromJson: (data) {
          if (data == null) return <String, dynamic>{};
          if (data is Map) return Map<String, dynamic>.from(data);
          return <String, dynamic>{};
        },
      );
      return response.success;
    } catch (_) {
      return false;
    }
  }

  /// Member profile - get members
  /// Expected response: { "success": true, "data": { "no_of_members": 0, "members": [] } }
  /// Returns the inner "data" so callers get { no_of_members, members }.
  Future<Map<String, dynamic>> getProfileMembers() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getProfileMembersUrl(),
      requiresAuth: true,
      fromJson: (data) {
        if (data == null) return <String, dynamic>{};
        if (data is! Map) return <String, dynamic>{};
        final body = Map<String, dynamic>.from(data);
        final inner = body['data'];
        if (inner is Map) {
          return Map<String, dynamic>.from(inner);
        }
        return body;
      },
    );

    if (response.success) {
      return response.data ?? {};
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Get members for a specific user ID
  Future<Map<String, dynamic>> getProfileMembersById(int userId) async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getProfileMembersByIdUrl(userId),
      requiresAuth: true,
      fromJson: (data) {
        if (data == null) return <String, dynamic>{};
        if (data is! Map) return <String, dynamic>{};
        final body = Map<String, dynamic>.from(data);
        final inner = body['data'];
        if (inner is Map) {
          return Map<String, dynamic>.from(inner);
        }
        return body;
      },
    );

    if (response.success) {
      return response.data ?? {};
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Profile branches (club/merchandiser). GET /api/profile/branches
  /// API returns { "success": true, "data": { "no_of_branches": 0, "branches": [] } }
  Future<Map<String, dynamic>> getProfileBranches() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getProfileBranchesUrl(),
      requiresAuth: true,
      fromJson: (data) {
        if (data == null) return <String, dynamic>{};
        if (data is Map) {
          final body = Map<String, dynamic>.from(data);
          final inner = body['data'] is Map
              ? Map<String, dynamic>.from(body['data'] as Map)
              : body;
          return inner;
        }
        return <String, dynamic>{};
      },
    );

    if (response.success) {
      return response.data ?? {};
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }

  /// Profile branches (club/merchandiser). POST /api/profile/branches
  /// Body: { "no_of_branches": 2, "branches": [ ... ] }
  Future<ApiResponse<Map<String, dynamic>>> saveProfileBranches(
    List<Map<String, dynamic>> branches, {
    int? noOfBranches,
    bool? allSportsSame,
  }) async {
    try {
      final count = noOfBranches ?? branches.length;
      final body = <String, dynamic>{
        'no_of_branches': count,
        'number_of_branches': count,
        if (allSportsSame != null) ...{
          'is_all_sports_same': allSportsSame ? 1 : 0,
          'all_sports_same': allSportsSame ? 1 : 0,
        },
        'branches': branches,
      };
      return await networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getProfileBranchesUrl(),
        requiresAuth: true,
        body: body,
        fromJson: (data) {
          if (data == null) return <String, dynamic>{};
          if (data is Map) return Map<String, dynamic>.from(data);
          return <String, dynamic>{};
        },
      );
    } on ApiException catch (e) {
      return ApiResponse.error(message: e.message, statusCode: e.statusCode);
    } catch (e) {
      return ApiResponse.error(
        message: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  /// Member profile - save members
  /// Body shape:
  /// { "members": [ ... ] }
  Future<ApiResponse<Map<String, dynamic>>> saveProfileMembers(
    List<Map<String, dynamic>> members,
  ) async {
    try {
      return await networkClient.post<Map<String, dynamic>>(
        ApiEndpoints.getProfileMembersUrl(),
        requiresAuth: true,
        body: {'members': members},
        fromJson: (data) {
          if (data == null) return <String, dynamic>{};
          if (data is Map) return Map<String, dynamic>.from(data);
          return <String, dynamic>{};
        },
      );
    } on ApiException catch (e) {
      return ApiResponse.error(message: e.message, statusCode: e.statusCode);
    } catch (e) {
      return ApiResponse.error(
        message: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  /// Get profile bank details
  /// Returns BankDetailsData with all bank and payment gateway fields
  Future<BankDetailsData> getBankDetails() async {
    try {
      final response = await networkClient.get<BankDetailsData>(
        ApiEndpoints.getBankDetailsUrl(),
        requiresAuth: true,
        fromJson: (data) {
          if (data == null) return BankDetailsData();
          final map = Map<String, dynamic>.from(data as Map);

          // Network client passes full response body, so unwrap:
          // { "success": true, "data": { "bank_details": { ...fields... } } }
          final dataField = map['data'];
          if (dataField is Map) {
            final inner = Map<String, dynamic>.from(dataField);
            final nested = inner['bank_details'];
            if (nested is Map) {
              return BankDetailsData.fromJson(
                Map<String, dynamic>.from(nested),
              );
            }
            // data field is itself the bank details object
            return BankDetailsData.fromJson(inner);
          }

          // Legacy fallback: bank_details at top level
          final nested = map['bank_details'];
          if (nested is Map) {
            return BankDetailsData.fromJson(Map<String, dynamic>.from(nested));
          }

          return BankDetailsData.fromJson(map);
        },
      );

      if (response.success && response.hasData) {
        return response.dataOrThrow;
      }

      return BankDetailsData();
    } catch (e) {
      // API may return 200 with empty body when no bank details exist yet
      return BankDetailsData();
    }
  }

  /// Get profile stripe payment methods (for Corporate role)
  /// GET /api/profile/stripe-payment-methods
  Future<List<StripePaymentMethodItem>> getStripePaymentMethods() async {
    try {
      final response = await networkClient.get<List<StripePaymentMethodItem>>(
        ApiEndpoints.getStripePaymentMethodsUrl(),
        requiresAuth: true,
        fromJson: (data) {
          if (data == null) return [];

          List rawList = [];
          if (data is List) {
            rawList = data;
          } else if (data is Map) {
            final map = Map<String, dynamic>.from(data);
            if (map['data'] is List) {
              rawList = map['data'] as List;
            } else if (map['data'] is Map && map['data']['data'] is List) {
              rawList = map['data']['data'] as List;
            }
          }

          return rawList
              .whereType<Map>()
              .map((item) => StripePaymentMethodItem.fromJson(Map<String, dynamic>.from(item)))
              .toList();
        },
      );

      if (response.success && response.hasData) {
        return response.dataOrThrow;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  /// Delete profile stripe payment method
  /// DELETE /api/profile/stripe-payment-methods/{id}
  Future<bool> deleteStripePaymentMethod(int id) async {
    try {
      final response = await networkClient.delete<Map<String, dynamic>>(
        ApiEndpoints.getDeleteStripePaymentMethodUrl(id),
        requiresAuth: true,
        fromJson: (data) =>
            data is Map<String, dynamic> ? data : <String, dynamic>{},
      );

      return response.success;
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        message: 'Failed to delete payment method: $e',
        statusCode: 0,
      );
    }
  }

  /// Save/update profile bank details
  /// Uses multipart/form-data for file upload support
  Future<ApiResponse<Map<String, dynamic>>> saveBankDetails({
    required Map<String, String> fields,
    File? bankPassbookFile,
  }) async {
    try {
      return await networkClient.postMultipart<Map<String, dynamic>>(
        ApiEndpoints.getBankDetailsUrl(),
        fields: fields,
        files: bankPassbookFile != null
            ? {'bank_passbook': bankPassbookFile}
            : null,
        requiresAuth: true,
        fromJson: (data) {
          if (data == null) return <String, dynamic>{};
          if (data is Map) return Map<String, dynamic>.from(data);
          return <String, dynamic>{};
        },
      );
    } on ApiException catch (e) {
      return ApiResponse.error(message: e.message, statusCode: e.statusCode);
    } catch (e) {
      return ApiResponse.error(
        message: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  /// Get nearby club branches
  /// GET /api/my-clubs/nearby-branches?distance_from=0&distance_to=10&type=all_clubs&user_latitude=...&user_longitude=...
  Future<NearbyBranchesResponse> getNearbyBranches({
    required double distanceFrom,
    required double distanceTo,
    String type = 'all_clubs',
    double? userLatitude,
    double? userLongitude,
    String? startDate = '',
    String? endDate = '',
    String? startTime = '',
    String? endTime = '',
  }) async {
    // Hardcoding Lat/Lng for temporary testing as requested by USER
    const effectiveLat = 21.1738;
    const effectiveLng = 79.0672;

    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getNearbyBranchesUrl(
        distanceFrom: distanceFrom,
        distanceTo: distanceTo,
        type: type,
        userLatitude: effectiveLat,
        userLongitude: effectiveLng,
        startDate: startDate,
        endDate: endDate,
        startTime: startTime,
        endTime: endTime,
      ),
      requiresAuth: true,
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (response.success && response.hasData) {
      return NearbyBranchesResponse.fromJson(response.dataOrThrow);
    }

    throw ApiException(
      message: response.message,
      statusCode: response.statusCode ?? 0,
    );
  }
}

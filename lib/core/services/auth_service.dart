import 'dart:convert';
import 'dart:io';

import 'package:smart_sports/auth/models/sign_in_response.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/common/models/api_response.dart';

import '../../auth/repository/auth_repository.dart';
import '../config/api_config.dart';
import '../constants/registration_constants.dart';
import '../exceptions/api_exception.dart';
import 'storage_service.dart';

/// Authentication service - Business logic layer
/// Provides high-level authentication operations
/// Uses AuthRepository for API calls and StorageService for persistence
class AuthService {
  final AuthRepository _authRepository = AuthRepository();
  final StorageService _storageService = StorageService();

  /// Sign in user
  Future<SignInResponse> signIn({
    required String email,
    required String password,
    bool keepMeLoggedIn = false,
  }) async {
    final request = SignInRequest(
      email: email,
      password: password,
      keepMeLoggedIn: keepMeLoggedIn ? 'true' : 'false',
    );
    final response = await _authRepository.signIn(request);

    // Token is automatically saved by AuthRepository via NetworkClient
    // But we also save user info for quick access
    if (response.accessToken.isNotEmpty) {
      await _storageService.saveString('user_email', email);
      await _storageService.saveString('user_id', response.user.id.toString());

      // Save user role if available
      if (response.user.userRole != null && response.user.userRole!.isNotEmpty) {
        await _storageService.saveString('user_role', response.user.userRole!);
      }

      // Save subscription type if available
      if (response.user.subscriptionType != null && response.user.subscriptionType!.isNotEmpty) {
        await _storageService.saveString('user_subscription_type', response.user.subscriptionType!);
      }

      // Save registration step if available
      final role = (response.user.userRole ?? '').trim().toLowerCase();
      final is4StepRole = role == 'club' ||
          role == 'member' ||
          role == 'merchandiser' ||
          role == 'merchandizer' ||
          role == 'merchandise';
      final requiredStep = is4StepRole ? 4 : 3;
      final step = response.user.currentStepNo ?? 0;

      if (response.user.currentStepNo != null) {
        await _storageService.saveString(
          RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
          response.user.currentStepNo.toString(),
        );
      }

      // If user hasn't reached required completion step, remove stale completion flag
      if (step < requiredStep && step < 999) {
        await _storageService.remove(
          RegistrationConstants.KEY_REGISTRATION_COMPLETE,
        );
      }

      if (role != 'member') {
        await _storageService.remove('family_details_submitted');
      }
      if (role != 'club') {
        await _storageService.remove('club_branch_details_submitted');
      }
      if (role != 'merchandiser' && role != 'merchandizer' && role != 'merchandise') {
        await _storageService.remove('merchandiser_branch_details_submitted');
      }



      if (response.activeMembershipPlan != null) {
        await _storageService.saveString(
          'active_membership_plan',
          jsonEncode(response.activeMembershipPlan!.toJson()),
        );
      } else {
        await _storageService.remove('active_membership_plan');
      }

      // Extract latitude and longitude and save if valid
      final userLatStr = response.user.latitude;
      final userLngStr = response.user.longitude;
      if (userLatStr != null && userLatStr.isNotEmpty) {
        final lat = double.tryParse(userLatStr);
        if (lat != null) await _storageService.saveDouble('user_latitude', lat);
      }
      if (userLngStr != null && userLngStr.isNotEmpty) {
        final lng = double.tryParse(userLngStr);
        if (lng != null) await _storageService.saveDouble('user_longitude', lng);
      }

      await _storageService.saveString('sign_in_response', jsonEncode(response.toJson()));
    }

    return response;
  }

  /// Sign up user
  Future<SignUpResponse> signUp(SignUpRequest request) async {
    final response = await _authRepository.signUp(request);

    // Save user info
    if (response.accessToken.isNotEmpty) {
      await _storageService.saveString('user_email', request.email);
      await _storageService.saveString('user_id', response.userId.toString());
      await updateStoredRegistrationStep('1');
      await _storageService.remove('user_role');
      await _storageService.remove(RegistrationConstants.KEY_TEMP_ROLE);
      await _storageService.remove(
        RegistrationConstants.KEY_REGISTRATION_COMPLETE,
      );
    }

    return response;
  }

  Future<StoreFCM> storeFcm(StoreFCMRequest request) async {
    return await _authRepository.storeFCM(request);
  }

  /// Send OTP to email
  /// Returns SendOtpResponse with success status and message
  Future<SendOtpResponse> sendOtp(String email) async {
    return await _authRepository.sendOtp(email);
  }

  /// Verify OTP
  /// Returns VerifyOtpResponse with verification status
  Future<VerifyOtpResponse> verifyOtp(String email, String otp) async {
    return await _authRepository.verifyOtp(email, otp);
  }

  /// Forgot password
  /// Returns ForgotPasswordResponse with success status, message, and token
  Future<ForgotPasswordResponse> forgotPassword(String email) async {
    return await _authRepository.forgotPassword(email);
  }

  /// Reset password
  Future<void> resetPassword({
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _authRepository.resetPassword(
      token: token,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
  }

  /// Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    // Basic validation
    if (newPassword != confirmPassword) {
      throw ApiException(message: 'Passwords do not match', statusCode: 400);
    }

    await _authRepository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }

  /// Update profile
  Future<UserProfile> updateProfile(UpdateProfileRequest request) async {
    return await _authRepository.updateProfile(request);
  }

  /// Upload profile image
  Future<String?> uploadProfileImage(File imageFile) async {
    final response = await _authRepository.uploadProfileImage(imageFile);
    // API response example: { "success": true, "message": "...", "image_url": "..." }
    // or as per doc: { "data": { "image_url": "..." } } ?
    // Doc says: "image_url": "..." at top level in example, but real structure might vary.
    // Let's check the map.
    if (response.containsKey('image_url')) {
      return response['image_url'] as String?;
    }
    // Check inside data object if present
    if (response['data'] is Map && response['data'].containsKey('image_url')) {
      return response['data']['image_url'] as String?;
    }

    return null;
  }

  /// Remove profile image
  Future<void> removeProfileImage() async {
    await _authRepository.removeProfileImage();
  }

  /// Remove bank passbook image from bank details
  Future<bool> removeBankPassbook() async {
    return await _authRepository.removeBankPassbook();
  }

  /// Get active FCM tokens for a user
  Future<List<String>> getActiveTokens(int userId) async {
    return await _authRepository.getActiveTokens(userId);
  }

  /// Logout user
  Future<void> logout() async {
    try {
      await _authRepository.logout();
    } finally {
      // Clear all local storage to ensure clean state for next session
      await _storageService.clearAll();
    }
  }

  /// Get user profile
  Future<UserProfile> getProfile(int userId) async {
    final profile = await _authRepository.getProfile(userId);

    // Save lat/lng locally to override device location
    final userLatStr = profile.latitude;
    final userLngStr = profile.longitude;
    if (userLatStr != null && userLatStr.isNotEmpty) {
      final lat = double.tryParse(userLatStr);
      if (lat != null) await _storageService.saveDouble('user_latitude', lat);
    }
    if (userLngStr != null && userLngStr.isNotEmpty) {
      final lng = double.tryParse(userLngStr);
      if (lng != null) await _storageService.saveDouble('user_longitude', lng);
    }

    return profile;
  }

  /// Check if user is authenticated
  Future<bool> isAuthenticated() async {
    final token = await _storageService.getString('auth_token');
    return token != null && token.isNotEmpty;
  }

  /// Get stored user email
  Future<String?> getStoredEmail() async {
    return await _storageService.getString('user_email');
  }

  /// Get stored user ID
  Future<int?> getStoredUserId() async {
    final idStr = await _storageService.getString('user_id');
    return idStr != null ? int.tryParse(idStr) : null;
  }

  /// Get stored user role (saved at sign-in; used when getProfile omits role)
  Future<String?> getStoredUserRole() async {
    return await _storageService.getString('user_role');
  }

  Future<ActiveMembershipPlan?> getStoredActiveMembershipPlan() async {
    final rawPlan = await _storageService.getString('active_membership_plan');
    if (rawPlan == null || rawPlan.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(rawPlan);
      if (decoded is Map<String, dynamic>) {
        return ActiveMembershipPlan.fromJson(decoded);
      }
      if (decoded is Map) {
        return ActiveMembershipPlan.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}

    return null;
  }

  Future<SignInResponse?> getStoredSignInResponse() async {
    final rawResponse = await _storageService.getString('sign_in_response');
    if (rawResponse == null || rawResponse.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(rawResponse);
      if (decoded is Map<String, dynamic>) {
        return SignInResponse.fromJson(decoded);
      }
      if (decoded is Map) {
        return SignInResponse.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}

    return null;
  }

  /// Check if user is authenticated (synchronous check against Config/Memory)
  bool isAuthenticatedNoWait() {
    return ApiConfig.authToken != null && ApiConfig.authToken!.isNotEmpty;
  }

  /// Get registration step
  Future<String?> getRegistrationStep() async {
    return await _storageService.getString(RegistrationConstants.KEY_REGISTRATION_STEP);
  }

  /// Update stored registration step in local storage and cached sign-in response.
  /// Forward-only: preserves higher progress step and updates cached sign-in response.
  Future<void> updateStoredRegistrationStep(dynamic step) async {
    final stepStr = step.toString();
    await _storageService.saveString(
      RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
      stepStr,
    );
    try {
      final raw = await _storageService.getString('sign_in_response');
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic> && decoded['user'] is Map) {
          decoded['user']['current_step_no'] = stepStr;
          await _storageService.saveString('sign_in_response', jsonEncode(decoded));
        }
      }
    } catch (_) {}
  }

  /// Get profile subscriptions
  Future<ProfileSubscriptionData> getSubscriptions() async {
    return await _authRepository.getSubscriptions();
  }

  /// Remove services from subscription by subscription_detail IDs.
  /// Requires auth.
  Future<void> removeServiceFromSubscription(List<int> subscriptionDetailIds) async {
    return await _authRepository.removeServiceFromSubscription(subscriptionDetailIds);
  }

  /// Increase user count for a subscription detail (club/merchandizer/freelancer/coach).
  /// When [changesApplicableFromToday] is "Yes", caller should also call
  /// [savePaymentInformation] with subscription_id and payment method after success.
  Future<void> updateIncreaseUserCountFromSubscription({
    required String subscriptionDetailId,
    required int userCount,
    required String changesApplicableFromToday,
  }) async {
    return await _authRepository.updateIncreaseUserCountFromSubscription(
      subscriptionDetailId: subscriptionDetailId,
      userCount: userCount,
      changesApplicableFromToday: changesApplicableFromToday,
    );
  }

  /// Decrease user count for a subscription detail.
  Future<void> updateDecreaseUserCountFromSubscription({
    required String subscriptionDetailId,
    required int userCount,
  }) async {
    return await _authRepository.updateDecreaseUserCountFromSubscription(
      subscriptionDetailId: subscriptionDetailId,
      userCount: userCount,
    );
  }

  /// Update item quantity for a subscription detail (update/remove service flow).
  Future<void> updateItemQtyFromSubscription({
    required String subscriptionDetailId,
    required int itemQty,
  }) async {
    return await _authRepository.updateItemQtyFromSubscription(
      subscriptionDetailId: subscriptionDetailId,
      itemQty: itemQty,
    );
  }

  /// Save payment information (signup flow or profile e.g. after increase user count).
  /// When [validate] is false, skips payment-method-specific validation (for profile use).
  Future<Map<String, dynamic>> savePaymentInformation(
    SavePaymentInformationRequest request, {
    bool validate = true,
  }) async {
    return await _authRepository.savePaymentInformation(request, validate: validate);
  }

  /// Get freelancer company details
  Future<Map<String, dynamic>> getCompanyDetails() async {
    return await _authRepository.getCompanyDetails();
  }

  /// Save/update freelancer company details
  Future<bool> saveCompanyDetails(Map<String, dynamic> body) async {
    return await _authRepository.saveCompanyDetails(body);
  }

  /// Member profile - get members
  Future<Map<String, dynamic>> getProfileMembers() async {
    return await _authRepository.getProfileMembers();
  }

  Future<Map<String, dynamic>> getProfileMembersById(int userId) async {
    return await _authRepository.getProfileMembersById(userId);
  }

  /// Member profile - save members
  Future<ApiResponse<Map<String, dynamic>>> saveProfileMembers(
    List<Map<String, dynamic>> members,
  ) async {
    return await _authRepository.saveProfileMembers(members);
  }

  /// Club/Merchandiser profile - get branches
  Future<Map<String, dynamic>> getProfileBranches() async {
    return await _authRepository.getProfileBranches();
  }

  /// Coach profile - associated clubs
  Future<Map<String, dynamic>> getAssociatedClubs() async {
    return await _authRepository.getAssociatedClubs();
  }

  Future<Map<String, dynamic>> updateAssociatedClubs(Map<String, dynamic> body) async {
    return await _authRepository.updateAssociatedClubs(body);
  }

  /// Block coach availability
  Future<Map<String, dynamic>> blockCoachAvailability({
    required String slotDate,
    required List<Map<String, String>> blocks,
    required String reason,
  }) async {
    return await _authRepository.blockCoachAvailability(
      slotDate: slotDate,
      blocks: blocks,
      reason: reason,
    );
  }

  /// Get coach availability blocks
  Future<Map<String, dynamic>> getCoachAvailabilityBlocks({
    String? fromDate,
    String? toDate,
    int? perPage,
  }) async {
    return await _authRepository.getCoachAvailabilityBlocks(
      fromDate: fromDate,
      toDate: toDate,
      perPage: perPage,
    );
  }

  /// Unblock coach availability
  Future<Map<String, dynamic>> unblockCoachAvailability({
    required int blockId,
    required String slotDate,
  }) async {
    return await _authRepository.unblockCoachAvailability(
      blockId: blockId,
      slotDate: slotDate,
    );
  }

  /// Get profile bank details
  Future<BankDetailsData> getBankDetails() async {
    return await _authRepository.getBankDetails();
  }

  /// Get profile stripe payment methods (for Corporate role)
  Future<List<StripePaymentMethodItem>> getStripePaymentMethods() async {
    return await _authRepository.getStripePaymentMethods();
  }

  /// Delete profile stripe payment method
  Future<bool> deleteStripePaymentMethod(int id) async {
    return await _authRepository.deleteStripePaymentMethod(id);
  }

  /// Save/update profile bank details
  Future<ApiResponse<Map<String, dynamic>>> saveBankDetails({
    required Map<String, String> fields,
    File? bankPassbookFile,
  }) async {
    return await _authRepository.saveBankDetails(
      fields: fields,
      bankPassbookFile: bankPassbookFile,
    );
  }

  /// Ping the server to check connectivity and verify the server responds with valid JSON
  Future<void> pingServer() async {
    await _authRepository.getSportsList(isActive: 1);
  }
}

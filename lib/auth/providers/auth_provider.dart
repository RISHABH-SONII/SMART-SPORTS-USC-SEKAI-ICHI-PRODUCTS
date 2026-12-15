import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/common/models/api_models.dart';

import '../../core/constants/registration_constants.dart';
import '../../core/exceptions/api_exception.dart';
import '../../core/network/network_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/storage_service.dart';
import '../models/sign_in_response.dart';
import '../repository/auth_repository.dart';
import '../utils/signup_details_helper.dart';

// ==================== Service Providers ====================

/// AuthService provider - Singleton service instance
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

/// AuthRepository provider - Singleton repository instance
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

// ==================== Auth State Provider ====================

/// Auth state notifier - Manages authentication state
final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authService = ref.watch(authServiceProvider);
  return AuthNotifier(authService);
});

/// Auth state notifier class
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;

  StreamSubscription? _authStatusSubscription;

  AuthNotifier(this._authService) : super(AuthState.initial()) {
    checkAuthStatus();

    // Listen for force logout events from NetworkClient (e.g. failed refresh)
    _authStatusSubscription = NetworkClient().authStatusStream.listen((
      isAuthenticated,
    ) {
      if (!isAuthenticated) {
        // Force logout
        state = AuthState.unauthenticated();
      }
    });
  }

  @override
  void dispose() {
    _authStatusSubscription?.cancel();
    super.dispose();
  }

  bool _isHtmlOrServerError(ApiException e) {
    final message = e.message.toLowerCase();
    final isParsingError =
        message.contains('parsing error') ||
        message.contains('formatexception') ||
        message.contains('unexpected character') ||
        message.contains('html') ||
        message.contains('doctype');
    final isServerErrorStatusCode = e.statusCode == 404 || e.statusCode >= 500;
    return isParsingError && isServerErrorStatusCode;
  }

  /// Check if user is already authenticated on app start
  Future<void> checkAuthStatus() async {
    try {
      // First verify the server is responding with valid JSON.
      // This detects Nginx/Apache HTML errors, format mismatches, and offline servers.
      await _authService.pingServer();
    } on ApiException catch (e) {
      if (_isHtmlOrServerError(e)) {
        state = AuthState.serverError(
          'Server is currently down or undergoing maintenance.',
        );
        return;
      }
      // For network connection errors (statusCode == 0), we do not treat it as a server down error.
      // We will fall through and allow the cached status checks below.
    } catch (_) {
      // Swallow unexpected errors in ping check and proceed to normal auth check
    }

    try {
      final isAuth = await _authService.isAuthenticated();
      if (isAuth) {
        final userId = await _authService.getStoredUserId();
        if (userId != null) {
          try {
            final user = await _authService.getProfile(userId);

            // Verify device token active status
            final isTokenActive = await _verifyDeviceTokenActive(userId);
            if (!isTokenActive) {
              state = AuthState.unauthenticated();
              return;
            }

            // If getProfile omits role (e.g. some APIs), use last stored role from sign-in
            final effectiveRole =
                (user.role != null && user.role!.trim().isNotEmpty)
                ? user.role
                : await _authService.getStoredUserRole();

            final activeMembershipPlan = await _authService
                .getStoredActiveMembershipPlan();
            final signInResponse = await _authService.getStoredSignInResponse();
            final subType =
                user.subscriptionType ?? signInResponse?.user.subscriptionType;

            final storedStepStr = await StorageService().getString(
              RegistrationConstants.KEY_LOCAL_REGISTRATION_STEP,
            );
            int? storedStep;
            if (storedStepStr != null && storedStepStr.trim().toLowerCase() == 'end') {
              storedStep = 999;
            } else {
              storedStep = int.tryParse(storedStepStr ?? '');
            }

            final familySubmitted = await StorageService().getString('family_details_submitted');
            if (familySubmitted == 'true' && (storedStep == null || storedStep < 3)) {
              storedStep = 3;
            }

            final branchSubmitted = await StorageService().getString('club_branch_details_submitted');
            if (branchSubmitted == 'true' && (storedStep == null || storedStep < 3)) {
              storedStep = 3;
            }

            // Always take forward-most progress to prevent stale cached login steps from regressing user
            final candidateSteps = [
              user.currentStep,
              signInResponse?.user.currentStepNo,
              storedStep,
            ].whereType<int>().toList();

            int? effectiveStep = candidateSteps.isNotEmpty
                ? candidateSteps.reduce((a, b) => a > b ? a : b)
                : null;

            // For member role at step 2, check if family members already exist on server
            if (effectiveRole?.trim().toLowerCase() == 'member' &&
                (effectiveStep == null || effectiveStep == 2)) {
              try {
                final membersData = await _authService.getProfileMembers();
                final membersList = membersData['members'];
                final noOfMembers = membersData['no_of_members'];
                if ((membersList is List && membersList.isNotEmpty) ||
                    (noOfMembers is num && noOfMembers > 0)) {
                  effectiveStep = 3;
                  await _authService.updateStoredRegistrationStep('3');
                  await StorageService().saveString('family_details_submitted', 'true');
                }
              } catch (_) {}
            }

            // For club role at step 2, check if branches already exist on server
            if (effectiveRole?.trim().toLowerCase() == 'club' &&
                (effectiveStep == null || effectiveStep == 2)) {
              try {
                final payload = await _authService.getProfileBranches();
                final rawBranches = payload['branches'];
                final noOfBranches = payload['no_of_branches'];
                if ((rawBranches is List && rawBranches.isNotEmpty) ||
                    (noOfBranches is num && noOfBranches > 0)) {
                  effectiveStep = 3;
                  await _authService.updateStoredRegistrationStep('3');
                  await StorageService().saveString('club_branch_details_submitted', 'true');
                }
              } catch (_) {}
            }

            final profileToUse = UserProfile(
              id: user.id,
              name: user.name,
              email: user.email,
              role: effectiveRole,
              phone: user.phone,
              avatar: user.avatar,
              currentStep: effectiveStep,
              firstname: user.firstname,
              lastname: user.lastname,
              addressLine1: user.addressLine1,
              addressLine2: user.addressLine2,
              addressLine3: user.addressLine3,
              city: user.city,
              state: user.state,
              zipCode: user.zipCode,
              country: user.country,
              sportsNames: user.sportsNames,
              companyName: user.companyName,
              designation: user.designation,
              department: user.department,
              officePhoneExt: user.officePhoneExt,
              officePhone: user.officePhone,
              mobilePhoneExt: user.mobilePhoneExt,
              mobilePhone: user.mobilePhone,
              faxCodeExt: user.faxCodeExt,
              faxNumber: user.faxNumber,
              companyWebsite: user.companyWebsite,
              invoiceType: user.invoiceType,
              isAllowedFamilyMembers: user.isAllowedFamilyMembers,
              timeZone: user.timeZone,
              companyLogoUrl: user.companyLogoUrl,
              defaultDateFormat: user.defaultDateFormat,
              subscriptionType: subType,
              employerName: user.employerName,
              hrFirstname: user.hrFirstname,
              hrLastname: user.hrLastname,
              hrEmailid: user.hrEmailid,
              isEmployerSupportHealthBenefits:
                  user.isEmployerSupportHealthBenefits,
              contactDate: user.contactDate,
              latitude: user.latitude,
              longitude: user.longitude,
              stripeAccountId: user.stripeAccountId,
              isAccountOnboarding: user.isAccountOnboarding,
              currency: user.currency,
            );

            state = AuthState.authenticated(
              profileToUse,
              activeMembershipPlan: activeMembershipPlan,
              signInResponse: signInResponse,
            );
            await SignupDetailsHelper.saveSignupDetails(
              addressLine1: profileToUse.addressLine1,
              addressLine2: profileToUse.addressLine2,
              city: profileToUse.city,
              state: profileToUse.state,
              zipCode: profileToUse.zipCode,
              country: profileToUse.country,
              timeZone: profileToUse.timeZone,
              officePhoneExt: profileToUse.officePhoneExt,
              officePhone: profileToUse.officePhone,
              mobilePhoneExt: profileToUse.mobilePhoneExt,
              mobilePhone: profileToUse.mobilePhone,
              companyWebsite: profileToUse.companyWebsite,
              defaultDateFormat: profileToUse.defaultDateFormat,
            );
            final uLat = double.tryParse(user.latitude ?? '');
            final uLng = double.tryParse(user.longitude ?? '');
            if (uLat != null && uLng != null) {
              StorageService().saveDouble('user_latitude', uLat);
              StorageService().saveDouble('user_longitude', uLng);
            }
            _syncFCMToken(userId);
          } on ApiException catch (e) {
            debugPrint(
              '⚠️ Profile fetch failed in checkAuthStatus: $e (Status: ${e.statusCode})',
            );
            if (_isHtmlOrServerError(e)) {
              state = AuthState.serverError(
                'Server is currently down or undergoing maintenance.',
              );
              return;
            }
            // If profile fetch fails with 404, the user record no longer exists
            // on the server. Clear all local auth data and navigate to auth shell.
            if (e.statusCode == 404) {
              debugPrint('⚠️ 404 on profile fetch — signing out user $userId');
              await signOut();
              return;
            }
            // If profile fetch fails and not in registration, invalidate session
            state = AuthState.unauthenticated();
          } catch (e) {
            debugPrint('⚠️ Unexpected error in checkAuthStatus: $e');
            // General exception fallback
            state = AuthState.unauthenticated();
          }
        } else {
          state = AuthState.unauthenticated();
        }
      } else {
        state = AuthState.unauthenticated();
      }
    } catch (e) {
      state = AuthState.error('Failed to check authentication status');
    }
  }

  /// Sign in user
  Future<void> signIn({
    required String email,
    required String password,
    bool keepMeLoggedIn = false,
  }) async {
    state = AuthState.loading();
    try {
      final response = await _authService.signIn(
        email: email,
        password: password,
        keepMeLoggedIn: keepMeLoggedIn,
      );
      final expiryDate = response.freeTrialExpiryDate;
      final remainingDays = response.freeTrial?.remainingDays;
      debugPrint(
        '=== Free Trial Expiry Date for user ${response.user.id}: $expiryDate (Remaining Days: $remainingDays) ===',
      );

      // Set state with sign-in profile first so user is logged in
      state = AuthState.authenticated(
        response.user.toUserProfile(),
        activeMembershipPlan: response.activeMembershipPlan,
        signInResponse: response,
      );
      _syncFCMToken(response.user.id);
      // Refetch full profile so profile screens get company_website, phone ext, etc.
      try {
        final fullProfile = await _authService.getProfile(response.user.id);
        // Always prefer sign-in role so we never overwrite with getProfile (e.g. getProfile returning "member" for merchandiser)
        final roleFromSignIn = response.user.userRole;
        final effectiveRole =
            (roleFromSignIn != null && roleFromSignIn.trim().isNotEmpty)
            ? roleFromSignIn
            : fullProfile.role;
        final profileToUse = UserProfile(
          id: fullProfile.id,
          name: fullProfile.name,
          email: fullProfile.email,
          role: effectiveRole,
          phone: fullProfile.phone,
          avatar: fullProfile.avatar,
          currentStep: response.user.currentStepNo ?? fullProfile.currentStep,
          firstname: fullProfile.firstname,
          lastname: fullProfile.lastname,
          addressLine1: fullProfile.addressLine1,
          addressLine2: fullProfile.addressLine2,
          addressLine3: fullProfile.addressLine3,
          city: fullProfile.city,
          state: fullProfile.state,
          zipCode: fullProfile.zipCode,
          country: fullProfile.country,
          sportsNames: fullProfile.sportsNames,
          companyName: fullProfile.companyName,
          designation: fullProfile.designation,
          department: fullProfile.department,
          officePhoneExt: fullProfile.officePhoneExt,
          officePhone: fullProfile.officePhone,
          mobilePhoneExt: fullProfile.mobilePhoneExt,
          mobilePhone: fullProfile.mobilePhone,
          faxCodeExt: fullProfile.faxCodeExt,
          faxNumber: fullProfile.faxNumber,
          companyWebsite: fullProfile.companyWebsite,
          invoiceType: fullProfile.invoiceType,
          isAllowedFamilyMembers: fullProfile.isAllowedFamilyMembers,
          timeZone: fullProfile.timeZone,
          companyLogoUrl: fullProfile.companyLogoUrl,
          defaultDateFormat: fullProfile.defaultDateFormat,
          // Profile API doesn't return subscription_type — preserve from sign-in response
          subscriptionType:
              response.user.subscriptionType ?? fullProfile.subscriptionType,
          latitude: fullProfile.latitude ?? response.user.latitude,
          longitude: fullProfile.longitude ?? response.user.longitude,
          stripeAccountId: fullProfile.stripeAccountId ?? response.user.stripeAccountId,
          isAccountOnboarding: fullProfile.isAccountOnboarding ?? response.user.isAccountOnboarding,
          currency: fullProfile.currency,
        );
        state = AuthState.authenticated(
          profileToUse,
          activeMembershipPlan: response.activeMembershipPlan,
          signInResponse: response,
        );
        await SignupDetailsHelper.saveSignupDetails(
          addressLine1: profileToUse.addressLine1,
          addressLine2: profileToUse.addressLine2,
          city: profileToUse.city,
          state: profileToUse.state,
          zipCode: profileToUse.zipCode,
          country: profileToUse.country,
          timeZone: profileToUse.timeZone,
          officePhoneExt: profileToUse.officePhoneExt,
          officePhone: profileToUse.officePhone,
          mobilePhoneExt: profileToUse.mobilePhoneExt,
          mobilePhone: profileToUse.mobilePhone,
          companyWebsite: profileToUse.companyWebsite,
          defaultDateFormat: profileToUse.defaultDateFormat,
        );
        final uLat = double.tryParse(fullProfile.latitude ?? response.user.latitude ?? '');
        final uLng = double.tryParse(fullProfile.longitude ?? response.user.longitude ?? '');
        if (uLat != null && uLng != null) {
          StorageService().saveDouble('user_latitude', uLat);
          StorageService().saveDouble('user_longitude', uLng);
        }
        _syncFCMToken(response.user.id);
      } catch (_) {
        // Keep sign-in profile on GET failure so user stays logged in
      }
    } catch (e) {
      state = AuthState.error(
        e is ApiException
            ? e.message
            : 'Something went wrong. Please try again.',
      );
    }
  }

  /// Sign up user
  Future<void> signUp(SignUpRequest request) async {
    state = AuthState.loading();
    try {
      final response = await _authService.signUp(request);
      final userProfile = UserProfile(
        id: response.user.id,
        name: response.user.fullName,
        email: response.user.email,
        role: null,
        phone: request.mobilePhone,
        avatar: null,
        addressLine1: request.addressLine1,
        addressLine2: request.addressLine2,
        city: request.city,
        state: request.state,
        zipCode: request.zipCode,
        country: request.country,
        timeZone: request.timeZone,
        officePhoneExt: request.officePhoneExt,
        officePhone: request.officePhone,
        mobilePhoneExt: request.mobilePhoneExt,
        mobilePhone: request.mobilePhone,
        companyWebsite: request.companyWebsite,
        defaultDateFormat: request.defaultDateFormat,
      );
      state = AuthState.authenticated(userProfile);
      _syncFCMToken(response.user.id);
      await SignupDetailsHelper.saveSignupDetails(
        addressLine1: request.addressLine1,
        addressLine2: request.addressLine2,
        city: request.city,
        state: request.state,
        zipCode: request.zipCode,
        country: request.country,
        timeZone: request.timeZone,
        officePhoneExt: request.officePhoneExt,
        officePhone: request.officePhone,
        mobilePhoneExt: request.mobilePhoneExt,
        mobilePhone: request.mobilePhone,
        companyWebsite: request.companyWebsite,
        defaultDateFormat: request.defaultDateFormat,
      );
      try {
        final fullProfile = await _authService.getProfile(response.user.id);
        state = AuthState.authenticated(fullProfile);
        _syncFCMToken(response.user.id);
        await SignupDetailsHelper.saveSignupDetails(
          addressLine1: fullProfile.addressLine1,
          addressLine2: fullProfile.addressLine2,
          city: fullProfile.city,
          state: fullProfile.state,
          zipCode: fullProfile.zipCode,
          country: fullProfile.country,
          timeZone: fullProfile.timeZone,
          officePhoneExt: fullProfile.officePhoneExt,
          officePhone: fullProfile.officePhone,
          mobilePhoneExt: fullProfile.mobilePhoneExt,
          mobilePhone: fullProfile.mobilePhone,
          companyWebsite: fullProfile.companyWebsite,
          defaultDateFormat: fullProfile.defaultDateFormat,
        );
      } catch (_) {}
    } catch (e) {
      state = AuthState.error(
        e is ApiException
            ? e.message
            : 'Something went wrong. Please try again.',
      );
    }
  }

  /// Change password
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    // We don't want to set global loading state here as it would replace the UI
    // Instead we just return the future and let the UI handle its own loading state
    // purely allowing the exception to propagate if any
    await _authService.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      confirmPassword: confirmPassword,
    );
  }

  /// Update profile
  Future<void> updateProfile(
    UpdateProfileRequest request, {
    bool refresh = true,
  }) async {
    // We intentionally don't set loading state here to allow UI to handle it (e.g. valid button state)
    // or we could if we want global blocking. Let's let UI handle it for better UX.
    await _authService.updateProfile(request);

    if (refresh) {
      await refreshProfile();
    }
  }

  /// Upload profile image
  Future<void> uploadProfileImage(File imageFile) async {
    // Let UI handle loading state if desired, or we confirm here.
    // Upload image
    await _authService.uploadProfileImage(imageFile);

    // Refresh full profile to ensure we have complete data
    // This is safer than optimistic updates as we ensure all fields are fresh
    await refreshProfile();
  }

  /// Remove profile image
  Future<void> removeProfileImage() async {
    // Call API
    await _authService.removeProfileImage();

    // Refresh full profile to update UI
    await refreshProfile();
  }

  /// Sign out user
  Future<void> signOut() async {
    try {
      await _authService.logout();
    } catch (_) {
      // API call failed (e.g. network error), but local storage is already
      // cleared in logout()'s finally block — still safe to mark unauthenticated.
    }
    // Always clear local auth state so the ref.listen guard in main.dart
    // fires and navigates to /auth, regardless of whether the API call succeeded.
    state = AuthState.unauthenticated();
  }

  /// Refresh user profile
  Future<void> refreshProfile() async {
    if (state.user == null) return;

    try {
      final user = await _authService.getProfile(state.user!.id);
      state = AuthState.authenticated(
        user,
        activeMembershipPlan: state.activeMembershipPlan,
        signInResponse: state.signInResponse,
      );
    } catch (_) {
      // Don't set error state — authStatusStream handles 401 cases via NetworkClient,
      // and network errors should not log the user out or surface a global error.
    }
  }

  /// Silently validates the current session without disrupting the UI.
  /// Called on app resume after a long background period.
  /// On success: refreshes the profile in state.
  /// On 401 (expired token + failed refresh): NetworkClient's authStatusStream
  ///   emits unauthenticated, which AuthNotifier picks up and sets unauthenticated
  ///   state — no error state is set, so main.dart's guard fires cleanly.
  /// On network error (offline): does nothing — the user should not be logged out
  ///   just because they have no internet on resume.
  Future<void> validateSession() async {
    if (!state.isAuthenticated || state.user == null) return;
    try {
      final user = await _authService.getProfile(state.user!.id);

      // Verify device token active status
      final isTokenActive = await _verifyDeviceTokenActive(state.user!.id);
      if (!isTokenActive) {
        state = AuthState.unauthenticated();
        return;
      }

      // Only update if still authenticated (stream may have already logged us out)
      if (state.isAuthenticated) {
        state = AuthState.authenticated(
          user,
          activeMembershipPlan: state.activeMembershipPlan,
          signInResponse: state.signInResponse,
        );
      }
    } on ApiException catch (e) {
      if (e.statusCode == 0) return; // Network/offline — keep user logged in
      // For 401: authStatusStream already set state to unauthenticated.
      // Don't set error state — let the stream-driven transition handle navigation.
    } catch (_) {
      // Any unexpected error — swallow silently, don't disrupt the user.
    }
  }

  /// Clear error state
  void clearError() {
    if (state.isAuthenticated) {
      state = AuthState.authenticated(
        state.user!,
        activeMembershipPlan: state.activeMembershipPlan,
        signInResponse: state.signInResponse,
      );
    } else {
      state = AuthState.unauthenticated();
    }
  }

  /// Update is_account_onboarding to 1 in the current authenticated state
  void markAccountOnboarded({String? stripeAccountId, int? branchId}) {
    if (state.isAuthenticated && state.signInResponse != null) {
      try {
        final currentResp = state.signInResponse!;
        final currentJson = currentResp.toJson();
        if (currentJson['user'] is Map) {
          (currentJson['user'] as Map)['is_account_onboarding'] = 1;
          if (stripeAccountId != null && stripeAccountId.trim().isNotEmpty) {
            (currentJson['user'] as Map)['stripe_account_id'] =
                stripeAccountId.trim();
          }
        }
        if (currentJson['details_data'] is Map &&
            currentJson['details_data']['club'] is Map) {
          (currentJson['details_data']['club'] as Map)['is_account_onboarding'] =
              1;
          if (stripeAccountId != null && stripeAccountId.trim().isNotEmpty) {
            (currentJson['details_data']['club'] as Map)['stripe_account_id'] =
                stripeAccountId.trim();
          }
        }
        final updatedResp = SignInResponse.fromJson(currentJson);

        UserProfile? updatedUser;
        if (state.user != null) {
          final userJson = state.user!.toJson();
          userJson['is_account_onboarding'] = 1;
          if (stripeAccountId != null && stripeAccountId.trim().isNotEmpty) {
            userJson['stripe_account_id'] = stripeAccountId.trim();
          }
          updatedUser = UserProfile.fromJson(userJson);
        }

        state = state.copyWith(
          signInResponse: updatedResp,
          user: updatedUser ?? state.user,
        );
        StorageService().saveString('sign_in_response', jsonEncode(currentJson));
      } catch (e) {
        debugPrint('⚠️ Error updating markAccountOnboarded in AuthNotifier: $e');
      }
    }
  }

  Future<void> _syncFCMToken(int userId) async {
    try {
      final fcmToken =
          NotificationService.deviceToken ??
          await NotificationService().fetchAndLogDeviceToken();
      if (fcmToken == null || fcmToken.isEmpty) {
        return;
      }

      final deviceInfo = DeviceInfoPlugin();
      String deviceId = 'unknown_device';
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? 'ios_device';
      }

      final request = StoreFCMRequest(
        userId: userId.toString(),
        deviceId: deviceId,
        fcmToken: fcmToken,
      );

      await _authService.storeFcm(request);
      debugPrint(
        '🔔 FCM token successfully synced to backend for user: $userId',
      );
    } catch (e) {
      debugPrint('❌ Failed to sync FCM token: $e');
    }
  }

  Future<bool> _verifyDeviceTokenActive(int userId) async {
    try {
      final fcmToken =
          NotificationService.deviceToken ??
          await NotificationService().fetchAndLogDeviceToken();
      debugPrint('🔍 _verifyDeviceTokenActive - Local FCM Token: $fcmToken');
      if (fcmToken == null || fcmToken.isEmpty) {
        debugPrint(
          '🔍 _verifyDeviceTokenActive - FCM token is null or empty. Skipping validation.',
        );
        return true;
      }

      final activeTokens = await _authService.getActiveTokens(userId);
      debugPrint(
        '🔍 _verifyDeviceTokenActive - Active tokens from server: $activeTokens',
      );
      if (!activeTokens.contains(fcmToken)) {
        debugPrint(
          '⚠️ Current device FCM token is not in active tokens. Logging out.',
        );
        return false;
      }
      debugPrint(
        '🔍 _verifyDeviceTokenActive - Current device FCM token is active.',
      );
    } catch (e) {
      debugPrint('Error verifying active device tokens: $e');
      // If API call fails, assume it is still active to avoid accidental logouts
      return true;
    }
    return true;
  }
}

/// Auth state class
class AuthState {
  final bool isLoading;
  final UserProfile? user;
  final ActiveMembershipPlan? activeMembershipPlan;
  final SignInResponse? signInResponse;
  final String? error;
  final bool isServerError;

  AuthState({
    required this.isLoading,
    this.user,
    this.activeMembershipPlan,
    this.signInResponse,
    this.error,
    this.isServerError = false,
  });

  factory AuthState.initial() => AuthState(isLoading: true);

  factory AuthState.loading() => AuthState(isLoading: true);

  factory AuthState.authenticated(
    UserProfile user, {
    ActiveMembershipPlan? activeMembershipPlan,
    SignInResponse? signInResponse,
  }) => AuthState(
    isLoading: false,
    user: user,
    activeMembershipPlan: activeMembershipPlan,
    signInResponse: signInResponse,
  );

  factory AuthState.unauthenticated() => AuthState(isLoading: false);

  factory AuthState.error(String error) =>
      AuthState(isLoading: false, error: error);

  factory AuthState.serverError(String error) =>
      AuthState(isLoading: false, error: error, isServerError: true);

  /// Check if user is authenticated
  bool get isAuthenticated => user != null && !isLoading;

  /// Check if there's an error
  bool get hasError => error != null && error!.isNotEmpty;

  /// Create a copy with updated values
  AuthState copyWith({
    bool? isLoading,
    UserProfile? user,
    ActiveMembershipPlan? activeMembershipPlan,
    SignInResponse? signInResponse,
    String? error,
    bool? isServerError,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      activeMembershipPlan: activeMembershipPlan ?? this.activeMembershipPlan,
      signInResponse: signInResponse ?? this.signInResponse,
      error: error,
      isServerError: isServerError ?? this.isServerError,
    );
  }
}

// ==================== Convenience Providers ====================

/// Current user provider - Returns authenticated user or null
final currentUserProvider = Provider<UserProfile?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.user;
});

/// Is authenticated provider - Returns true if user is authenticated
final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.isAuthenticated;
});

/// User ID provider - Returns current user ID or null
final userIdProvider = Provider<int?>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.id;
});

final activeMembershipPlanProvider = Provider<ActiveMembershipPlan?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.activeMembershipPlan;
});

final signInResponseProvider = Provider<SignInResponse?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.signInResponse;
});

/// A provider to check if a specific service is accessible for the currently logged-in user.
/// Usage: `ref.watch(isServiceAccessibleProvider('service_slug'))`
final isServiceAccessibleProvider = Provider.family<bool, String>((
  ref,
  serviceSlug,
) {
  final signInResponse = ref.watch(signInResponseProvider);
  if (signInResponse == null) return false;
  return signInResponse.isServiceAccessible(serviceSlug);
});

/// A provider to check if the user has an approved paid subscription for a service slug.
final isPaidSubscriptionApprovedProvider = Provider.family<bool, String>((
  ref,
  serviceSlug,
) {
  final signInResponse = ref.watch(signInResponseProvider);
  if (signInResponse == null) return false;
  return signInResponse.isPaidSubscriptionApproved(serviceSlug);
});



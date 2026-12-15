import '../config/api_config.dart';

/// Centralized API endpoints configuration
/// All API endpoints should be defined here
class ApiEndpoints {
  // ==================== Authentication ====================
  static const String signIn = '/sign-in';
  static const String signUp = '/sign-up';
  static const String storeFCM = '/user-device/store';
  static const String removeFCM = '/user-device/remove';
  static const String activeTokens = '/user-device/tokens';
  static const String logout = '/logout';
  static const String refreshToken = '/refresh-token';
  static const String profile = '/profile';

  /// Profile API (GET current user profile) – use this for GET user-profile
  static const String userProfile = '/user-profile';
  static const String updateProfile = '/update-profile';
  static const String uploadImage = '/upload-image';
  static const String sendOtp = '/send-otp';
  static const String verifyOtp = '/verify-email';
  static const String checkEmailVerification = '/check-verified-email-or-not';
  static const String forgotPassword = '/password/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String changePassword = '/change-password';
  static const String subscriptions = '/profile/subscriptions';
  static const String removeServiceFromSubscription = '/remove-service-from-subscription';
  static const String updateIncreaseUserCountFromSubscription =
      '/update-increase-user-count-from-subscription';
  static const String updateDecreaseUserCountFromSubscription =
      '/update-decrease-user-count-from-subscription';
  static const String updateItemQtyFromSubscription =
      '/update-item-qty-from-subscription';
  static const String bankDetails = '/profile/bank-details';
  static const String removeBankPassbook = '/profile/remove-bank-passbook';
  static const String companyDetails = '/profile/company-details';
  static const String profileMembers = '/profile/members';
  static const String profileBranches = '/profile/branches';
  static const String associatedClubs = '/profile/associated-clubs';
  static const String coachAvailabilityBlock = '/coach-availability/block';
  static const String coachAvailabilityBlocks = '/coach-availability/blocks';
  static const String coachAvailabilityUnblock = '/coach-availability/unblock';
  static const String userFinancial  = '/users-financial';

  // ==================== Club Registration ====================
  static const String clubSignupStep1 = '/signup-club';
  static const String clubSignupStep2 = '/signup-club-branch';
  static const String uploadClubBranchImage = '/upload-club-branch-image';

  // ==================== Corporate Registration ====================
  static const String corporateSignup = '/signup-corporate';

  // ==================== Coach Registration ====================
  static const String coachSignup = '/signup-coach';
  static const String coachExperienceLevelSignup = '/signup-coach-experience-levels';

  // ==================== Freelancer Registration ====================
  static const String freelancerSignup = '/signup-freelancer';

  // ==================== Merchandizer Registration ====================
  static const String merchandizerSignup = '/signup-merchandizer';
  static const String merchandizerBranchSignup = '/signup-merchandizer-branch';

  // ==================== Member Registration ====================
  // Ensure these match the backend exactly
  static const String signupMemberRole = '/signup-member-role';
  static const String signupFamilyMember = '/signup-family-member';
  static const String signupChooseMembershipType = '/signup-chooseMembershipType';

  // ==================== Free Membership Plan ====================
  static const String membershipPlanFree = '/membership-plan-free';

  // ==================== Paid Services ====================
  static const String paidServicesList = '/paid-services-list';
  static const String saveOptionalPaidServices = '/save-optional-paid-services';

  // ==================== Stripe Payment ====================
  static const String stripeCreateSetupIntent = '/stripe/create-setup-intent';
  static const String stripeStorePaymentMethod = '/stripe/store-payment-method';
  static const String stripeCreateSubscription = '/stripe/create-subscription';
  static const String savePaymentInformation = '/signup-savePaymentInformation';
  static const String stripePaymentMethods = '/profile/stripe-payment-methods';
  static const String createCourtOwnerAccount = '/create-court-owner-account';
  static const String onboardingAccount = '/onboarding-account';
  static const String verifyOnboard = '/accounts/verify-onboard';
  static const String checkOnboardingLink = '/check-onboarding-link';

  // ==================== Club and Branch Lists ====================
  static const String getAllClubList = '/signup-getAllClubList';
  static const String getAllClubBranchList = '/signup-getAllClubBranchList';
  static const String signupMembersClubList = '/signup-members-club-list';
  static String getSignupMembersClubListUrl(int userId) =>
      '${ApiConfig.apiBaseUrl}$signupMembersClubList/$userId';
  static const String getMerchandizerBranchList = '/signup-getMerchandizerBranchList';
  static const String deleteMerchandizerBranch = '/signup-deleteMerchandizerBranch';
  static const String removeMerchandizerBranchById = '/remove-merchandizer-branch-by-id';
  static const String removeClubBranchById = '/remove-club-branch-by-id';
  static const String getAllCoachClubs = '/signup-getAllCoachClubs';
  static const String deleteCoachClub = '/signup-deleteCoachClub';

  // ==================== Sports ====================
  static const String sportsList = '/sports-list';

  // ==================== Coach Experience Levels ====================
  static const String mstCoachExperienceLevel = '/mst-coach-experience-level';

  // ==================== Club Days ====================
  static const String mstClubDays = '/mst-club-days';

  // ==================== Membership Age Groups ====================
  static const String mstMembershipAgeGroup = '/mst-membership-age-group';

  // ==================== Corporate List ====================
  static const String corporateList = '/corporate-list';

  // ==================== City and Location ====================
  static const String getCity = '/get-city';

  static String getCitiesUrl(String city) => '${ApiConfig.apiBaseUrl}$getCity/$city';
  static const String getCountryStateByCity = '/get-country-state-by-city';

  // ==================== Phone Codes ====================
  static const String phoneCode = '/phone-code';

  // ==================== Time Zone ====================
  static const String timeZone = '/time-zone';

  // ==================== Bookings ====================
  static const String bookings = '/bookings';
  static const String bookingDetails = '/bookings'; // /bookings/{id}
  static const String createBooking = '/bookings';
  static const String updateBooking = '/bookings'; // /bookings/{id}
  static const String cancelBooking = '/bookings'; // /bookings/{id}/cancel
  static const String bookingHistory = '/bookings/history';
  static const String shareViaEmail = '/bookings/share';
  static String get shareViaEmailUrl => '${ApiConfig.apiBaseUrl}$shareViaEmail';

  // ==================== Events ====================
  static const String events = '/events';
  static const String eventDetails = '/events'; // /events/{id}
  static const String createEvent = '/events';
  static const String updateEvent = '/events'; // /events/{id}
  static const String deleteEvent = '/events'; // /events/{id}
  static const String subscribeToEvent = '/events'; // /events/{id}/subscribe

  // ==================== Users ====================
  static const String users = '/users';
  static const String userDetails = '/users'; // /users/{id}
  static const String createUser = '/users';
  static const String updateUser = '/users'; // /users/{id}
  static const String deleteUser = '/users'; // /users/{id}
  static const String userStatus = '/users'; // /users/{id}/status

  // ==================== Courts ====================
  static const String courts = '/courts';
  static const String courtDetails = '/courts'; // /courts/{id}
  static const String createCourt = '/courts';
  static const String updateCourt = '/courts'; // /courts/{id}
  static const String deleteCourt = '/courts'; // /courts/{id}
  static const String courtAvailability = '/courts'; // /courts/{id}/availability

  static const String clubCreateCourt = '/club/court';
  static const String clubUpdateCourt = '/club/courts/update';

  // ==================== Transactions ====================
  static const String transactions = '/transactions';
  static const String transactionDetails = '/transactions'; // /transactions/{id}

  static const String downloadInvoice = '/download-invoice';
  static const String downloadReceipt = '/download-receipt';

  // ==================== Transactions ====================
  static const String getTransactions = '/get-transactions';

  // ==================== Referrals ====================
  static const String referrals = '/referrals';
  static const String inviteReferral = '/referrals/invite';
  static const String invite = '/invite';
  static const String referralStats = '/referrals/stats';
  static const String reminderReferral = '/reminderReferral';
  static const String deleteReferral = '/deleteReferral';

  // ==================== Customer Support ====================
  static const String supportTickets = '/support/tickets';
  static const String createTicket = '/support/tickets';
  static const String ticketDetails = '/support/tickets'; // /support/tickets/{id}

  // ==================== Site Settings ====================
  static const String siteSettings = '/site-setting';

  // ==================== Notifications ====================
  static const String notifications = '/notifications';

  // ==================== Coaches ====================
  static const String getAllCoachesList = '/get-all-coaches-list';

  static String getAllCoachesListUrl({int? page, int? perPage}) {
    final params = <String>[];
    if (page != null) params.add('page=$page');
    if (perPage != null) params.add('per_page=$perPage');
    if (params.isEmpty) {
      return '${ApiConfig.apiBaseUrl}$getAllCoachesList';
    }
    return '${ApiConfig.apiBaseUrl}$getAllCoachesList?${params.join('&')}';
  }

  // ==================== Club / Branch / Sports ===================
  /// GET: {{base_url}}/api/club/branch/sports
  static const String clubBranchSports = '/club/branch/sports';
  static const String getClubs = '/get-clubs';
  static const String mstDistanceUnit = '/mst-distance-unit';

  static String getMstDistanceUnitUrl() =>
      '${ApiConfig.apiBaseUrl}$mstDistanceUnit?perPage=100&orderBy=id|ASC&is_active=1';

  static String getClubBranchSportsUrl() => '${ApiConfig.apiBaseUrl}$clubBranchSports';

  static const String clubCourtById = '/club/courts/get-by-id';

  static String getClubCourtByIdUrl() => '${ApiConfig.apiBaseUrl}$clubCourtById';

  static String uploadCourtImageUrl() => '${ApiConfig.baseUrl}/club/courts/upload-image';

  static String getClubPlayersUrl(int clubId) =>
      '${ApiConfig.apiBaseUrl}/club/$clubId/players';

  // ==================== My Clubs ====================
  static const String myClubs = '/my-clubs';
  static const String nearbyBranches = '/my-clubs/nearby-branches';
  static const String toggleFavouriteClub = '/my-clubs/toggle-favourite';

  static String getMyClubsUrl({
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
  }) {
    final params = <String, String>{};

    params['sport'] = (sport != null && sport.trim().isNotEmpty && sport != 'Sport')
        ? _capitalize(sport.trim())
        : '';
    params['club_name'] = (clubName != null && clubName.trim().isNotEmpty)
        ? _capitalize(clubName.trim())
        : '';
    params['coach'] = (coach != null && coach.trim().isNotEmpty)
        ? _capitalize(coach.trim())
        : '';
    params['rating'] = (rating != null && rating.trim().isNotEmpty)
        ? rating.trim()
        : '';
    params['location_city'] = (locationCity != null && locationCity.trim().isNotEmpty)
        ? _capitalize(locationCity.trim())
        : '';
    params['type'] = type;

    if (commonSearch != null && commonSearch.trim().isNotEmpty) {
      params['common_search'] = commonSearch.trim();
    }

    if (status != null &&
        status.trim().isNotEmpty &&
        status.toLowerCase() != 'select' &&
        status.toLowerCase() != 'all') {
      params['status'] = status.trim().toLowerCase();
    }

    if (startTime != null && startTime.trim().isNotEmpty && startTime != 'HH:MM') {
      params['start_time'] = _normalizeTime(startTime.trim());
    }

    if (endTime != null && endTime.trim().isNotEmpty && endTime != 'HH:MM') {
      params['end_time'] = _normalizeTime(endTime.trim());
    }

    if (days != null &&
        days.trim().isNotEmpty &&
        days.toLowerCase() != 'select' &&
        days.toLowerCase() != 'all' &&
        days.toLowerCase() != 'all days') {
      params['days'] = days.trim().toLowerCase();
    }

    if (startDate != null && startDate.trim().isNotEmpty) {
      params['start_date'] = startDate.trim();
    }

    if (endDate != null && endDate.trim().isNotEmpty) {
      params['end_date'] = endDate.trim();
    }

    if (perPage != null && perPage > 0) {
      params['per_page'] = perPage.toString();
    }

    if (page != null && page > 0) {
      params['page'] = page.toString();
    }

    final queryParts = <String>[];
    params.forEach((key, value) {
      if (key == 'start_time' || key == 'end_time') {
        // Raw colon format for time: e.g. 09:00, 12:00
        queryParts.add('$key=$value');
      } else {
        queryParts.add('$key=${Uri.encodeQueryComponent(value)}');
      }
    });

    final queryString = queryParts.join('&');
    final baseUrl = '${ApiConfig.apiBaseUrl}$myClubs';
    return queryString.isNotEmpty ? '$baseUrl?$queryString' : baseUrl;
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  static String _normalizeTime(String time) {
    final parts = time.split(':');
    if (parts.length >= 2) {
      return '${parts[0].padLeft(2, '0')}:${parts[1].padLeft(2, '0')}';
    }
    return time;
  }

  static String getClubByIdUrl(int clubId) {
    return '${ApiConfig.apiBaseUrl}$myClubs/$clubId';
  }

  // ==================== Court Delete / Schedule Delete Validation ====================

  static const String courtEndDate = '/court-end-date';
  static const String clubCourtScheduleValidation = '/club/court/schedule-validation';
  static const String clubCourtScheduleDelete = '/club/court/schedule-delete';
  static const String checkCourtBooking = '/check-court-booking';

  /// GET: /api/court-end-date/{courtId}
  static String courtEndDateUrl(int courtId) =>
      '${ApiConfig.apiBaseUrl}$courtEndDate/$courtId';

  /// DELETE: /api/club/court/{courtId}
  static String deleteCourtUrl(int courtId) =>
      '${ApiConfig.apiBaseUrl}$clubCreateCourt/$courtId';

  /// GET: /api/club/court/schedule-validation
  static String scheduleValidationUrl() =>
      '${ApiConfig.apiBaseUrl}$clubCourtScheduleValidation';

  /// POST: /api/club/court/schedule-delete
  static String deleteCourtScheduleUrl() =>
      '${ApiConfig.apiBaseUrl}$clubCourtScheduleDelete';

  /// POST: /api/check-court-booking
  static String checkCourtBookingUrl() => '${ApiConfig.apiBaseUrl}$checkCourtBooking';

  static String getToggleFavouriteClubUrl() {
    return '${ApiConfig.apiBaseUrl}$toggleFavouriteClub';
  }

  static String getCourtShowByIdUrl(int scheduleId) =>
      '${ApiConfig.baseUrl}/api/club/courts/show/$scheduleId';

  static String getNearbyBranchesUrl({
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
  }) {
    final params = StringBuffer();
    final distFromStr = distanceFrom == null
        ? ''
        : (distanceFrom is num ? distanceFrom.round().toString() : distanceFrom.toString());
    final distToStr = distanceTo == null
        ? ''
        : (distanceTo is num ? distanceTo.round().toString() : distanceTo.toString());
    final latStr = userLatitude == null ? '' : userLatitude.toString();
    final lngStr = userLongitude == null ? '' : userLongitude.toString();

    // params.write('distance_from=$distFromStr');
    // params.write('&distance_to=$distToStr');a
    // params.write('&type=$type');
    // params.write('&user_latitude=$latStr');
    // params.write('&user_longitude=$lngStr');
    //
    // final apiStartDate = startDate ?? '';
    // final apiEndDate = endDate ?? '';
    //
    // params.write('&start_date=$apiStartDate');
    // params.write('&end_date=$apiEndDate');
    // params.write('&start_time=${startTime ?? ""}');
    // params.write('&end_time=${endTime ?? ""}');
    //
    // if (status != null && status.isNotEmpty) {
    //   params.write('&status=${Uri.encodeComponent(status)}');
    // }

    if (sport != null && sport.isNotEmpty) {
      params.write('&sport=${Uri.encodeComponent(sport)}');
    }

    if (cityName != null && cityName.isNotEmpty) {
      params.write('&city_name=${Uri.encodeComponent(cityName)}');
    }

    return '${ApiConfig.apiBaseUrl}$nearbyBranches?$params';
  }

  // ==================== Club Courts ====================
  static const String clubCourts = '/club/courts';

  static String getClubCourtsUrl() => '${ApiConfig.apiBaseUrl}$clubCourts';

  // ==================== Slots ====================
  static const String getSlots = '/get-slots';
  static const String getFullSlots = '/get-full-slots';
  static const String getCalendarData = '/get-calendar-data';

  static String getSlotsUrl() => '${ApiConfig.apiBaseUrl}$getSlots';

  static String getFullSlotsUrl() => '${ApiConfig.apiBaseUrl}$getFullSlots';

  static String getCalendarDataUrl() => '${ApiConfig.apiBaseUrl}$getCalendarData';

  // ==================== Club / Courts (Schedule) ====================
  // /// POST: {{base_url}}/api/club/court
  // static const String clubCreateCourtSchedule = '/club/court';

  /// POST: {{base_url}}/api/club/courts/update
  static const String clubUpdateCourtSchedule = '/club/courts/update';

  /// GET: {{base_url}}/api/club/courts/get-by-id?sport_id=1&branch_id=10
  static const String clubGetCourtScheduleByBranchSport = '/club/courts/get-by-id';

  // static const String getSlots = '/get-slots';

  // ==================== Club Courts Import / Export ====================

  static const String clubCourtExport = '/club/courts/export';
  static const String clubCourtImport = '/club/courts/import';
  static const String clubCourtImportValidation = '/club/courts/import-validation';

  static String getClubCourtExportUrl() => '${ApiConfig.apiBaseUrl}$clubCourtExport';

  static String getClubCourtImportUrl() => '${ApiConfig.apiBaseUrl}$clubCourtImport';

  static String getClubCourtImportValidationUrl() =>
      '${ApiConfig.apiBaseUrl}$clubCourtImportValidation';

  // ==================== Helper Methods ====================
  // Club / Courts (Schedule)
  static String getClubsUrl() => '${ApiConfig.apiBaseUrl}$getClubs';

  // static String getSlotsUrl() =>
  //     '${ApiConfig.apiBaseUrl}$getSlots';

  static String createClubCourtUrl() => '${ApiConfig.apiBaseUrl}$clubCreateCourt';

  // 🔹 Update Court
  // static const String clubUpdateCourt = '/club/courts/update';

  static String updateClubCourtUrl() => '${ApiConfig.apiBaseUrl}$clubUpdateCourt';

  // static String getClubCreateCourtScheduleUrl() =>
  //     '${ApiConfig.apiBaseUrl}$clubCreateCourtSchedule';

  static String getClubUpdateCourtScheduleUrl() =>
      '${ApiConfig.apiBaseUrl}$clubUpdateCourtSchedule';

  static String getByIdClubUpdateCourtScheduleUrl() =>
      '${ApiConfig.apiBaseUrl}$clubGetCourtScheduleByBranchSport';

  static String getClubCourtScheduleByBranchSportUrl({
    required int branchId,
    required int sportId,
  }) =>
      '${ApiConfig.apiBaseUrl}$clubGetCourtScheduleByBranchSport'
      '?sport_id=$sportId&branch_id=$branchId';

  // ==================== Helper Methods ====================
  // Club / Branch / Sports
  // static String getClubBranchSportsUrl() =>
  //     '${ApiConfig.apiBaseUrl}$clubBranchSports';

  // Authentication
  static String getSignInUrl() => '${ApiConfig.apiBaseUrl}$signIn';

  static String getSignUpUrl() => '${ApiConfig.apiBaseUrl}$signUp';
  static String getStoreFCMUrl() => '${ApiConfig.apiBaseUrl}$storeFCM';
  static String getRemoveFCMUrl() => '${ApiConfig.apiBaseUrl}$removeFCM';
  static String getActiveTokensUrl(int userId) => '${ApiConfig.apiBaseUrl}$activeTokens/$userId';

  static String getLogoutUrl() => '${ApiConfig.apiBaseUrl}$logout';

  static String getRefreshTokenUrl() => '${ApiConfig.apiBaseUrl}$refreshToken';

  static String getProfileUrl(int userId) =>
      '${ApiConfig.apiBaseUrl}$userProfile/$userId';

  static String getUpdateProfileUrl() => '${ApiConfig.apiBaseUrl}$updateProfile';

  static String getUploadImageUrl() => '${ApiConfig.apiBaseUrl}$uploadImage';

  static String getRemoveProfileImageUrl() =>
      '${ApiConfig.apiBaseUrl}/remove-profile-image';

  static String getSendOtpUrl() => '${ApiConfig.apiBaseUrl}$sendOtp';

  static String getVerifyOtpUrl() => '${ApiConfig.apiBaseUrl}$verifyOtp';

  static String getCheckEmailVerificationUrl() =>
      '${ApiConfig.apiBaseUrl}$checkEmailVerification';

  static String getForgotPasswordUrl() => '${ApiConfig.apiBaseUrl}$forgotPassword';

  static String getResetPasswordUrl() => '${ApiConfig.apiBaseUrl}$resetPassword';

  static String getChangePasswordUrl() => '${ApiConfig.apiBaseUrl}$changePassword';

  static String getSubscriptionsUrl() => '${ApiConfig.apiBaseUrl}$subscriptions';

  static String getRemoveServiceFromSubscriptionUrl() =>
      '${ApiConfig.apiBaseUrl}$removeServiceFromSubscription';

  static String getUpdateIncreaseUserCountFromSubscriptionUrl() =>
      '${ApiConfig.apiBaseUrl}$updateIncreaseUserCountFromSubscription';

  static String getUpdateDecreaseUserCountFromSubscriptionUrl() =>
      '${ApiConfig.apiBaseUrl}$updateDecreaseUserCountFromSubscription';

  static String getUpdateItemQtyFromSubscriptionUrl() =>
      '${ApiConfig.apiBaseUrl}$updateItemQtyFromSubscription';

  static String getBankDetailsUrl() => '${ApiConfig.apiBaseUrl}$bankDetails';

  static String getRemoveBankPassbookUrl() =>
      '${ApiConfig.apiBaseUrl}$removeBankPassbook';

  static String getCompanyDetailsUrl() => '${ApiConfig.apiBaseUrl}$companyDetails';

  static String getProfileMembersUrl() => '${ApiConfig.apiBaseUrl}$profileMembers';

  static String getProfileMembersByIdUrl(int userId) =>
      '${ApiConfig.apiBaseUrl}$profileMembers/$userId';

  static String getProfileBranchesUrl() => '${ApiConfig.apiBaseUrl}$profileBranches';

  static String getAssociatedClubsUrl() => '${ApiConfig.apiBaseUrl}$associatedClubs';
  static String getCoachAvailabilityBlockUrl() => '${ApiConfig.apiBaseUrl}$coachAvailabilityBlock';
  static String getCoachAvailabilityUnblockUrl() => '${ApiConfig.apiBaseUrl}$coachAvailabilityUnblock';
  static String getCoachAvailabilityBlocksUrl({
    String? fromDate,
    String? toDate,
    int? perPage,
  }) {
    final params = <String>[];
    if (fromDate != null && fromDate.isNotEmpty) {
      params.add('from_date=$fromDate');
    }
    if (toDate != null && toDate.isNotEmpty) {
      params.add('to_date=$toDate');
    }
    if (perPage != null) {
      params.add('per_page=$perPage');
    }
    if (params.isEmpty) {
      return '${ApiConfig.apiBaseUrl}$coachAvailabilityBlocks';
    }
    return '${ApiConfig.apiBaseUrl}$coachAvailabilityBlocks?${params.join('&')}';
  }

  // Club Registration
  static String getClubSignupUrl() => '${ApiConfig.apiBaseUrl}$clubSignupStep1';

  static String getClubSignupStep2Url() => '${ApiConfig.apiBaseUrl}$clubSignupStep2';

  static String getUploadClubBranchImageUrl() =>
      '${ApiConfig.apiBaseUrl}$uploadClubBranchImage';

  // Corporate Registration
  static String getCorporateSignupUrl() => '${ApiConfig.apiBaseUrl}$corporateSignup';

  // Coach Registration
  static String getCoachSignupUrl() => '${ApiConfig.apiBaseUrl}$coachSignup';

  static String getCoachExperienceLevelSignupUrl() =>
      '${ApiConfig.apiBaseUrl}$coachExperienceLevelSignup';

  // Freelancer Registration
  static String getFreelancerSignupUrl() => '${ApiConfig.apiBaseUrl}$freelancerSignup';

  // Merchandizer Registration
  static String getMerchandizerSignupUrl() =>
      '${ApiConfig.apiBaseUrl}$merchandizerSignup';

  static String getMerchandizerBranchSignupUrl() =>
      '${ApiConfig.apiBaseUrl}$merchandizerBranchSignup';

  // Member Registration
  static String getSignupMemberRoleUrl() => '${ApiConfig.apiBaseUrl}$signupMemberRole';

  static String getSignupFamilyMemberUrl() =>
      '${ApiConfig.apiBaseUrl}$signupFamilyMember';

  static String getSignupChooseMembershipTypeUrl() =>
      '${ApiConfig.apiBaseUrl}$signupChooseMembershipType';

  // Free Membership Plan
  static String getMembershipPlanFreeUrl(String userRole) =>
      '${ApiConfig.apiBaseUrl}$membershipPlanFree?user_role=$userRole';

  // Paid Services
  static String getPaidServicesListUrl({String? userRole}) {
    final baseUrl = '${ApiConfig.apiBaseUrl}$paidServicesList';
    if (userRole != null && userRole.isNotEmpty) {
      return '$baseUrl?user_role=$userRole';
    }
    return baseUrl;
  }

  static String getSaveOptionalPaidServicesUrl() =>
      '${ApiConfig.apiBaseUrl}$saveOptionalPaidServices';

  // Stripe Payment
  static String getStripeCreateSetupIntentUrl() =>
      '${ApiConfig.apiBaseUrl}$stripeCreateSetupIntent';

  static String getStripeStorePaymentMethodUrl() =>
      '${ApiConfig.apiBaseUrl}$stripeStorePaymentMethod';

  static String getStripeCreateSubscriptionUrl() =>
      '${ApiConfig.apiBaseUrl}$stripeCreateSubscription';

  static String getSavePaymentInformationUrl() =>
      '${ApiConfig.apiBaseUrl}$savePaymentInformation';

  static String getStripePaymentMethodsUrl() =>
      '${ApiConfig.apiBaseUrl}$stripePaymentMethods';

  static String getDeleteStripePaymentMethodUrl(int id) =>
      '${ApiConfig.apiBaseUrl}$stripePaymentMethods/$id';

  static String getCreateCourtOwnerAccountUrl() =>
      '${ApiConfig.apiBaseUrl}$createCourtOwnerAccount';

  static String getOnboardingAccountUrl() =>
      '${ApiConfig.apiBaseUrl}$onboardingAccount';

  static String getVerifyOnboardUrl() =>
      '${ApiConfig.apiBaseUrl}$verifyOnboard';

  static String getCheckOnboardingLinkUrl() =>
      '${ApiConfig.apiBaseUrl}$checkOnboardingLink';

  // Club and Branch Lists
  static String getAllClubListUrl() => '${ApiConfig.apiBaseUrl}$getAllClubList';

  static String getAllClubBranchListUrl() =>
      '${ApiConfig.apiBaseUrl}$getAllClubBranchList';

  static String getMerchandizerBranchListUrl(int merchandizerId) =>
      '${ApiConfig.apiBaseUrl}$getMerchandizerBranchList/$merchandizerId';

  static String getDeleteMerchandizerBranchUrl(int branchId) =>
      '${ApiConfig.apiBaseUrl}$deleteMerchandizerBranch/$branchId';

  static String getRemoveMerchandizerBranchByIdUrl() =>
      '${ApiConfig.apiBaseUrl}$removeMerchandizerBranchById';

  static String getRemoveClubBranchByIdUrl() =>
      '${ApiConfig.apiBaseUrl}$removeClubBranchById';

  static String getGetAllCoachClubsUrl(int coachId) =>
      '${ApiConfig.apiBaseUrl}$getAllCoachClubs/$coachId';

  static String getDeleteCoachClubUrl(int id) =>
      '${ApiConfig.apiBaseUrl}$deleteCoachClub/$id';

  // Sports
  static String getSportsListUrl({String? orderBy, String? sportsName, int? isActive}) {
    final baseUrl = '${ApiConfig.apiBaseUrl}$sportsList';
    final params = <String, String>{};

    if (orderBy != null) params['orderBy'] = orderBy;
    if (sportsName != null && sportsName.isNotEmpty) params['sports_name'] = sportsName;
    if (isActive != null) params['is_active'] = isActive.toString();

    if (params.isEmpty) return baseUrl;

    final queryString = params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
    return '$baseUrl?$queryString';
  }

  // Coach Experience Levels
  static String getMstCoachExperienceLevelUrl({
    int? perPage,
    String? orderBy,
    String? commonSearch,
    String? name,
    int? isActive,
    int? page,
  }) {
    final baseUrl = '${ApiConfig.apiBaseUrl}$mstCoachExperienceLevel';
    final params = <String, String>{};

    if (perPage != null) params['perPage'] = perPage.toString();
    if (orderBy != null) params['orderBy'] = orderBy;
    if (commonSearch != null && commonSearch.isNotEmpty) {
      params['common_search'] = commonSearch;
    }
    if (name != null && name.isNotEmpty) params['name'] = name;
    if (isActive != null) params['is_active'] = isActive.toString();
    if (page != null) params['page'] = page.toString();

    if (params.isEmpty) return baseUrl;

    final queryString = params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
    return '$baseUrl?$queryString';
  }

  // Club Days
  static String getMstClubDaysUrl({
    int? perPage,
    String? orderBy,
    String? commonSearch,
    String? name,
    int? isActive,
    int? page,
  }) {
    final baseUrl = '${ApiConfig.apiBaseUrl}$mstClubDays';
    final params = <String, String>{};

    if (perPage != null) params['perPage'] = perPage.toString();
    if (orderBy != null) params['orderBy'] = orderBy;
    if (commonSearch != null && commonSearch.isNotEmpty) {
      params['common_search'] = commonSearch;
    }
    if (name != null && name.isNotEmpty) params['name'] = name;
    if (isActive != null) params['is_active'] = isActive.toString();
    if (page != null) params['page'] = page.toString();

    if (params.isEmpty) return baseUrl;

    final queryString = params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
    return '$baseUrl?$queryString';
  }

  // Membership Age Groups
  static String getMstMembershipAgeGroupUrl({
    int? perPage,
    String? orderBy,
    String? commonSearch,
    String? name,
    int? isActive,
    int? page,
  }) {
    final baseUrl = '${ApiConfig.apiBaseUrl}$mstMembershipAgeGroup';
    final params = <String, String>{};

    if (perPage != null) params['perPage'] = perPage.toString();
    if (orderBy != null) params['orderBy'] = orderBy;
    if (commonSearch != null && commonSearch.isNotEmpty) {
      params['common_search'] = commonSearch;
    }
    if (name != null && name.isNotEmpty) params['name'] = name;
    if (isActive != null) params['is_active'] = isActive.toString();
    if (page != null) params['page'] = page.toString();

    if (params.isEmpty) return baseUrl;

    final queryString = params.entries
        .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
    return '$baseUrl?$queryString';
  }

  // Corporate List
  static String getCorporateListUrl(String query) =>
      '${ApiConfig.apiBaseUrl}$corporateList?employer_name=${Uri.encodeComponent(query)}';

  // City and Location
  static String getCitySearchUrl(String search) =>
      '${ApiConfig.apiBaseUrl}$getCity/${Uri.encodeComponent(search.trim())}';

  static String getCountryStateByCityUrl(int cityId) =>
      '${ApiConfig.apiBaseUrl}$getCountryStateByCity/$cityId';

  // Phone Codes
  static String getPhoneCodeUrl() => '${ApiConfig.apiBaseUrl}$phoneCode';

  // Time Zone
  static String getTimeZoneUrl() => '${ApiConfig.apiBaseUrl}$timeZone';

  // Bookings
  static String getBookingsUrl() => '${ApiConfig.apiBaseUrl}$bookings';

  static String getBookingDetailsUrl(
    String id, {
    bool showMoreDetails = false,
  }) =>
      showMoreDetails
          ? '${ApiConfig.apiBaseUrl}$bookingDetails/$id?show_more_details=1'
          : '${ApiConfig.apiBaseUrl}$bookingDetails/$id';

  static String getCreateBookingUrl() => '${ApiConfig.apiBaseUrl}$createBooking';

  static String getCreateBookingPaymentUrl(String id) => '${ApiConfig.apiBaseUrl}/createBookingPayment/$id';

  static String getBookingStripeWebhookUrl() => '${ApiConfig.apiBaseUrl}/booking/stripe/webhook';

  static String getSaveStripePaymentDetailsUrl(String id) => '${ApiConfig.apiBaseUrl}/save-stripe-payment-details/$id';

  static String getUpdateBookingUrl(String id) =>
      '${ApiConfig.apiBaseUrl}$updateBooking/$id';

  static String getCancelBookingUrl(String id) =>
      '${ApiConfig.apiBaseUrl}$cancelBooking/$id/cancel';

  static String getBookingHistoryUrl() => '${ApiConfig.apiBaseUrl}$bookingHistory';

  static const String bookingPaymentDetails = '/bookings/payment/details';

  static String getBookingPaymentDetailsUrl() =>
      '${ApiConfig.apiBaseUrl}$bookingPaymentDetails';

  static String getBookingPlayersUrl(int branchId) =>
      '${ApiConfig.apiBaseUrl}$bookings/$branchId/players';

  static String getBookingCoachesUrl(int branchId) =>
      '${ApiConfig.apiBaseUrl}$bookings/$branchId/coaches';

  static const String bookingCollaboration = '/booking/collabration';
  static const String bookingCollaborationCancel = '/booking/collabration/cancel';

  static String getBookingCollaborationUrl() =>
      '${ApiConfig.apiBaseUrl}$bookingCollaboration';

  static String getBookingCollaborationCancelUrl() =>
      '${ApiConfig.apiBaseUrl}$bookingCollaborationCancel';

  static const String bookingAcceptReject = '/booking/acceptreject';

  static String getBookingAcceptRejectUrl() =>
      '${ApiConfig.apiBaseUrl}$bookingAcceptReject';

  static String getBookingCheckInUrl(int bookingId) =>
      '${ApiConfig.apiBaseUrl}$bookings/$bookingId/check-in';

  // Events
  static String getEventsUrl() => '${ApiConfig.apiBaseUrl}$events';

  static String getEventDetailsUrl(String id) =>
      '${ApiConfig.apiBaseUrl}$eventDetails/$id';

  static String getCreateEventUrl() => '${ApiConfig.apiBaseUrl}$createEvent';

  static String getUpdateEventUrl(String id) => '${ApiConfig.apiBaseUrl}$updateEvent/$id';

  static String getDeleteEventUrl(String id) => '${ApiConfig.apiBaseUrl}$deleteEvent/$id';

  static String getSubscribeToEventUrl(String id) =>
      '${ApiConfig.apiBaseUrl}$subscribeToEvent/$id/subscribe';

  // Users
  static String getUsersUrl() => '${ApiConfig.apiBaseUrl}$users';

  static String getUserDetailsUrl(String id) => '${ApiConfig.apiBaseUrl}$userDetails/$id';

  static String getCreateUserUrl() => '${ApiConfig.apiBaseUrl}$createUser';

  static String getUpdateUserUrl(String id) => '${ApiConfig.apiBaseUrl}$updateUser/$id';

  static String getDeleteUserUrl(String id) => '${ApiConfig.apiBaseUrl}$deleteUser/$id';

  static String getUserStatusUrl(String id) =>
      '${ApiConfig.apiBaseUrl}$userStatus/$id/status';

  // Courts
  static String getCourtsUrl() => '${ApiConfig.apiBaseUrl}$courts';

  static String getCourtDetailsUrl(String id) =>
      '${ApiConfig.apiBaseUrl}$courtDetails/$id';

  static String getCreateCourtUrl() => '${ApiConfig.apiBaseUrl}$createCourt';

  static String getUpdateCourtUrl(String id) => '${ApiConfig.apiBaseUrl}$updateCourt/$id';

  static String getDeleteCourtUrl(String id) => '${ApiConfig.apiBaseUrl}$deleteCourt/$id';

  static String getCourtAvailabilityUrl(String id) =>
      '${ApiConfig.apiBaseUrl}$courtAvailability/$id/availability';

  // Transactions
  // static String getTransactionsUrl() => '${ApiConfig.apiBaseUrl}$transactions';
  static String getTransactionDetailsUrl(String id) =>
      '${ApiConfig.apiBaseUrl}$transactionDetails/$id';

  static String getTransactionsUrl() => '${ApiConfig.apiBaseUrl}$getTransactions';

  static String getDownloadInvoiceUrl(int transactionId) =>
      '${ApiConfig.apiBaseUrl}$downloadInvoice/$transactionId';

  static String getDownloadReceiptUrl(int transactionId) =>
      '${ApiConfig.apiBaseUrl}$downloadReceipt/$transactionId';

  // Referrals
  static String getReferralsUrl() => '${ApiConfig.apiBaseUrl}$referrals';

  static String getInviteReferralUrl() => '${ApiConfig.apiBaseUrl}$inviteReferral';

  static String getInviteUrl() => '${ApiConfig.apiBaseUrl}$invite';

  static String getReferralStatsUrl() => '${ApiConfig.apiBaseUrl}$referralStats';

  static String getReminderReferralUrl(int id) =>
      '${ApiConfig.apiBaseUrl}$reminderReferral/$id';

  static String getDeleteReferralUrl(int id) =>
      '${ApiConfig.apiBaseUrl}$deleteReferral/$id';

  // ==================== Customer Support ====================
  static const String complaints = '/complaints';
  static const String registerComplaint = '/complaint';
  static const String complaintStatus = '/status';
  static String getSupportTicketsUrl() => '${ApiConfig.apiBaseUrl}$supportTickets';
  static String getCreateTicketUrl() => '${ApiConfig.apiBaseUrl}$createTicket';

  static String getTicketDetailsUrl(String id) =>
      '${ApiConfig.apiBaseUrl}$ticketDetails/$id';
  static String getComplaintsUrl() => '${ApiConfig.apiBaseUrl}$complaints';
  static String getRegisterComplaintUrl() => '${ApiConfig.apiBaseUrl}$registerComplaint';
  static String getComplaintStatusUrl(int id) =>
      '${ApiConfig.apiBaseUrl}$complaintStatus/$id';

  static const String conversation = '/conversation';
  static const String sendMessage = '/send';

  static String getConversationUrl(int complaintId) =>
      '${ApiConfig.apiBaseUrl}$conversation/$complaintId';

  static String getSendMessageUrl() => '${ApiConfig.apiBaseUrl}$sendMessage';

  static const String complaintUsersList = '/complaint-users-list';
  static String getComplaintUsersListUrl(String roleName) =>
      '${ApiConfig.apiBaseUrl}$complaintUsersList?role_name=$roleName';

  // Site Settings
  static String getSiteSettingsUrl({
    int edit = 0,
    int paypalEdit = 1,
    int stripeEdit = 1,
    int editMail = 0,
  }) {
    return '${ApiConfig.apiBaseUrl}$siteSettings?edit=$edit&paypalEdit=$paypalEdit&stripeEdit=$stripeEdit&editMail=$editMail';
  }

  static String getUpdateSiteSettingsUrl() => '${ApiConfig.apiBaseUrl}$siteSettings';

  // ==================== Notifications ====================
  static String getNotificationsUrl() => '${ApiConfig.apiBaseUrl}$notifications/all';
  static String markNotificationReadUrl() => '${ApiConfig.apiBaseUrl}$notifications/mark-read';

  // ==================== Rating and Review ====================
  static const String ratingReview = '/rating-review';

  static String getRatingReviewUrl() => '${ApiConfig.apiBaseUrl}$ratingReview';

  static String updateRatingReviewStatusUrl(int reviewId) =>
      '${ApiConfig.apiBaseUrl}$ratingReview/$reviewId/status';

  // ==================== Reserve Slots ====================
  static const String reserveSlots = '/reserve-slots';

  static String getReserveSlotsUrl() => '${ApiConfig.apiBaseUrl}$reserveSlots';

  static String getDeleteReservedSlotsUrl([dynamic bookingIdOrZero = 0]) =>
      '${ApiConfig.apiBaseUrl}/bookings/$bookingIdOrZero/delete';

  // ==================== Terms of Service ====================
  static const String termsOfServiceLatest = '/terms-of-service-get-latest-version';
  static const String termsOfServiceVersions = '/terms-of-service-versions';
  
  static String getTermsOfServiceLatestUrl() => '${ApiConfig.apiBaseUrl}$termsOfServiceLatest';
  
  static String getTermsOfServiceVersionsUrl() => '${ApiConfig.apiBaseUrl}$termsOfServiceVersions';

  // ==================== Stripe Onboarding Manual ====================
  static const String stripeOnboardingManual = '/stripe-onboarding-manual';
  static const String stripeOnboardingManualPdfDownload =
      '/stripe-onboarding-manual/pdf/download';

  static String getStripeOnboardingManualUrl() =>
      '${ApiConfig.apiBaseUrl}$stripeOnboardingManual';

  static String getStripeOnboardingManualPdfDownloadUrl() =>
      '${ApiConfig.apiBaseUrl}$stripeOnboardingManualPdfDownload';
  static String getUserFinancial([int? userId]) => userId != null && userId > 0
      ? '${ApiConfig.apiBaseUrl}$userFinancial/$userId'
      : '${ApiConfig.apiBaseUrl}$userFinancial';

  // ==================== Business Days Settings ====================
  static const String clubBusinessDays = '/club/business-days';

  static String getClubBusinessDaysUrl() =>
      '${ApiConfig.apiBaseUrl}$clubBusinessDays';
}

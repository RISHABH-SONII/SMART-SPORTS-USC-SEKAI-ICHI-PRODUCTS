import 'dart:convert';

import 'package:json_annotation/json_annotation.dart';
import 'package:smart_sports/common/models/api_models.dart';

part 'sign_in_response.g.dart';

@JsonSerializable(explicitToJson: true)
class SignInResponse {
  @JsonKey(name: 'access_token')
  final String accessToken;

  @JsonKey(name: 'token_type')
  final String tokenType;

  final SignInUser user;

  @JsonKey(name: 'details_data', fromJson: _detailsDataFromJson)
  final DetailsData? detailsData;

  @JsonKey(
    name: 'active_membership_plan',
    fromJson: _activeMembershipPlanFromJson,
  )
  final ActiveMembershipPlan? activeMembershipPlan;

  @JsonKey(
    name: 'membership_plan_details_as_per_userrole',
    fromJson: _membershipPlanDetailsAsPerUserRoleFromJson,
  )
  final List<MembershipPlanDetails>? membershipPlanDetailsAsPerUserRole;

  @JsonKey(name: 'free_trial', fromJson: _freeTrialFromJson)
  final FreeTrial? freeTrial;

  SignInResponse({
    required this.accessToken,
    required this.tokenType,
    required this.user,
    this.detailsData,
    this.activeMembershipPlan,
    this.membershipPlanDetailsAsPerUserRole,
    this.freeTrial,
  });

  factory SignInResponse.fromJson(Map<String, dynamic> json) =>
      _$SignInResponseFromJson(json);

  static DetailsData? _detailsDataFromJson(dynamic json) {
    if (json == null) return null;
    if (json is Map<String, dynamic>) {
      return DetailsData.fromJson(json);
    }
    if (json is Map) {
      return DetailsData.fromJson(Map<String, dynamic>.from(json));
    }
    if (json is List) {
      for (final item in json) {
        if (item is Map) {
          return DetailsData.fromJson(Map<String, dynamic>.from(item));
        }
      }
      return null;
    }
    return null;
  }

  static ActiveMembershipPlan? _activeMembershipPlanFromJson(dynamic json) {
    if (json == null) return null;
    if (json is Map<String, dynamic>) {
      return ActiveMembershipPlan.fromJson(json);
    }
    if (json is Map) {
      return ActiveMembershipPlan.fromJson(Map<String, dynamic>.from(json));
    }
    if (json is List) {
      for (final item in json) {
        if (item is Map) {
          return ActiveMembershipPlan.fromJson(Map<String, dynamic>.from(item));
        }
      }
      return null;
    }
    return null;
  }

  static FreeTrial? _freeTrialFromJson(dynamic json) {
    if (json == null) return null;
    if (json is Map<String, dynamic>) {
      return FreeTrial.fromJson(json);
    }
    if (json is Map) {
      return FreeTrial.fromJson(Map<String, dynamic>.from(json));
    }
    if (json is List) {
      for (final item in json) {
        if (item is Map) {
          return FreeTrial.fromJson(Map<String, dynamic>.from(item));
        }
      }
      return null;
    }
    return null;
  }

  void printActiveAndTrialPlans() {
    print('==================================================');
    print('=== SMART SPORTS MEMBERSHIP PLANS LOG ===');

    // 1. Active (Paid/Approved) Plans
    print('--- Active Paid Membership Plans ---');
    final activePlans = activeMembershipPlan?.subscriptionDetails;
    if (activePlans == null || activePlans.isEmpty) {
      print('  No active paid membership plans found.');
    } else {
      for (final plan in activePlans) {
        final name =
            plan.membershipPlanName ??
            plan.membershipNameSlug ??
            'Unknown Plan';
        final slug =
            plan.membershipPlanSlug ??
            plan.membershipNameSlug ??
            'unknown_slug';
        final status = plan.itemSubscriptionStatus?.trim() ?? 'Unknown';
        final amount = plan.netTotalAmount ?? '0.00';
        print(
          '  • Plan: $name (Slug: $slug) | Status: $status | Amount: $amount',
        );
      }
    }

    // 2. Free Trial / Accessible without paying plans
    print('--- Plans Accessible Without Paying (Trial/Free Access) ---');
    final isTrialActive = isFreeTrialActive;
    if (isTrialActive) {
      final expiry = freeTrialExpiryDate;
      final expiryText = expiry != null
          ? "${expiry.year}-${expiry.month.toString().padLeft(2, '0')}-${expiry.day.toString().padLeft(2, '0')}"
          : 'unknown';
      final int remainingDays = expiry != null
          ? expiry.difference(DateTime.now()).inDays
          : 0;
      print(
        '  Free trial is ACTIVE until: $expiryText ($remainingDays days remaining).',
      );
      final role = user.userRole?.trim().toLowerCase() ?? '';
      final trialServices = freeTrialServicesByRole[role] ?? const {};
      if (trialServices.isEmpty) {
        print('  No trial services defined for role: $role.');
      } else {
        print('  Accessible trial plans/services:');
        for (final service in trialServices) {
          print('  • $service');
        }
      }
    } else {
      print('  No active free trial / free access period.');
    }
    print('==================================================');
  }

  Map<String, dynamic> toJson() => _$SignInResponseToJson(this);

  String get token => accessToken;

  // Free trial services map per role
  static const Map<String, Set<String>> freeTrialServicesByRole = {
    'member': {
      'member_priority_booking',
      'member_special_discounts',
      'member_events_tournaments',
      'member_forum',
      'member_slack',
    },
    'club': {
      'club_access_to_members_all_roles',
      'club_events_tournaments',
      'club_forum',
      'club_slack',
    },
    'corporate': {
      'corporate_events_tournaments',
      'corporate_forum',
      'corporate_slack',
    },
    'merchandizer': {
      'merchandizer_access_clubs',
      'merchandizer_access_to_members_all_roles',
      'merchandizer_events_tournaments',
      'merchandizer_forum',
      'merchandizer_slack',
    },
    'merchandiser': {
      'merchandizer_access_clubs',
      'merchandizer_access_to_members_all_roles',
      'merchandizer_events_tournaments',
      'merchandizer_forum',
      'merchandizer_slack',
    },
    'coach': {
      'coach_priority_booking',
      'coach_special_discounts',
      'coach_access_clubs',
      'coach_access_to_members_all_roles',
      'coach_events_tournaments',
      'coach_forum',
      'coach_slack',
    },
    'freelancer': {
      'freelancer_access_clubs',
      'freelancer_access_to_members_all_roles',
      'freelancer_events_tournaments',
      'freelancer_forum',
      'freelancer_slack',
    },
  };

  /// Get the computed free trial expiry date.
  DateTime? get freeTrialExpiryDate {
    if (freeTrial != null) {
      final endDateStr = freeTrial!.endDate;
      if (endDateStr != null && endDateStr.trim().isNotEmpty) {
        final parsed = _parseFlexibleDate(endDateStr);
        if (parsed != null) return parsed;
      }
    }
    // Fallback: YYYY-MM-DD or other formats from user.createdAt plus 30 days
    final createdStr = user.createdAt;
    if (createdStr.trim().isNotEmpty) {
      final created = _parseFlexibleDate(createdStr);
      if (created != null) {
        return created.add(const Duration(days: 30));
      }
    }
    return null;
  }

  /// Check if the free trial period is still active (not expired).
  bool get isFreeTrialActive {
    if (freeTrial != null) {
      if (freeTrial!.isActive == false) return false;
      if (freeTrial!.remainingDays != null && freeTrial!.remainingDays! > 0) {
        return true;
      }
      final endDateStr = freeTrial!.endDate;
      if (endDateStr != null && endDateStr.trim().isNotEmpty) {
        final endDate = _parseFlexibleDate(endDateStr);
        if (endDate != null) {
          final now = DateTime.now();
          final todayMidnight = DateTime(now.year, now.month, now.day);
          final targetMidnight = DateTime(
            endDate.year,
            endDate.month,
            endDate.day,
          );
          return targetMidnight.isAfter(todayMidnight) ||
              targetMidnight.isAtSameMomentAs(todayMidnight);
        }
      }
    }

    // Fallback using user.createdAt
    final expiry = freeTrialExpiryDate;
    if (expiry == null) return false;
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final targetMidnight = DateTime(expiry.year, expiry.month, expiry.day);
    return targetMidnight.isAfter(todayMidnight) ||
        targetMidnight.isAtSameMomentAs(todayMidnight);
  }

  /// Main method to check if a specific service is accessible for the user
  bool isServiceAccessible(String serviceSlug) {
    final normalizedSlug = serviceSlug.trim().toLowerCase();

    // Helper to match slugs flexibly (e.g. 'priority_booking' or 'member_priority_booking')
    bool isSlugMatch(String? target) {
      if (target == null) return false;
      final normalizedTarget = target.trim().toLowerCase();
      if (normalizedTarget == normalizedSlug) return true;

      String cleanSlug(String slug) {
        String s = slug.trim().toLowerCase();
        for (final r in [
          'member_',
          'club_',
          'coach_',
          'freelancer_',
          'corporate_',
          'merchandiser_',
          'merchandizer_',
        ]) {
          if (s.startsWith(r)) {
            s = s.substring(r.length);
          }
        }
        return s;
      }

      return cleanSlug(normalizedTarget) == cleanSlug(normalizedSlug);
    }

    final role = user.userRole?.trim().toLowerCase() ?? '';
    final trialServices = freeTrialServicesByRole[role] ?? const {};
    final isTrialServiceSlug = trialServices.any((s) => isSlugMatch(s));

    if (isFreeTrialActive && isTrialServiceSlug) {
      return true;
    }

    // Find the membership plan details for this service slug
    final planDetail = membershipPlanDetailsAsPerUserRole?.firstWhere(
      (plan) => isSlugMatch(plan.nameSlug),
      orElse: () => MembershipPlanDetails(id: -1),
    );

    // If the plan exists and is "Free"
    if (planDetail != null && planDetail.id != -1) {
      final isFreePlan = planDetail.serviceType?.toLowerCase() == 'free';
      if (isFreePlan) {
        // Only accessible if trial is active (today or future end date)
        if (isFreeTrialActive) {
          return true;
        } else {
          // If expired, check if item_subscription_status from subscriptionDetails/subscribedMembershipPlans is 'approved'
          final isApproved =
              activeMembershipPlan?.subscribedMembershipPlans?.any((detail) {
                final slug = detail.membershipNameSlug;
                final planSlug = detail.membershipPlanSlug;
                final status = detail.itemSubscriptionStatus
                    ?.trim()
                    .toLowerCase();
                final isSlug = isSlugMatch(slug) || isSlugMatch(planSlug);
                return isSlug && status == 'approved';
              }) ??
              activeMembershipPlan?.subscriptionDetails?.any((detail) {
                final slug = detail.membershipNameSlug;
                final planSlug = detail.membershipPlanSlug;
                final status = detail.itemSubscriptionStatus
                    ?.trim()
                    .toLowerCase();
                final isSlug = isSlugMatch(slug) || isSlugMatch(planSlug);
                return isSlug && status == 'approved';
              }) ??
              false;
          return isApproved;
        }
      }
    }

    // Otherwise, check if user has paid for this service and it is approved
    final isPaidApproved =
        activeMembershipPlan?.subscribedMembershipPlans?.any((detail) {
          final slug = detail.membershipNameSlug;
          final planSlug = detail.membershipPlanSlug;
          final status = detail.itemSubscriptionStatus?.trim().toLowerCase();
          final isSlug = isSlugMatch(slug) || isSlugMatch(planSlug);
          return isSlug && status == 'approved';
        }) ??
        activeMembershipPlan?.subscriptionDetails?.any((detail) {
          final slug = detail.membershipNameSlug;
          final planSlug = detail.membershipPlanSlug;
          final status = detail.itemSubscriptionStatus?.trim().toLowerCase();
          final isSlug = isSlugMatch(slug) || isSlugMatch(planSlug);
          return isSlug && status == 'approved';
        }) ??
        false;

    return isPaidApproved;
  }

  /// Check if the user has an approved paid subscription for the given service slug.
  bool isPaidSubscriptionApproved(String serviceSlug) {
    final normalizedSlug = serviceSlug.trim().toLowerCase();

    bool isSlugMatch(String? target) {
      if (target == null) return false;
      final normalizedTarget = target.trim().toLowerCase();
      if (normalizedTarget == normalizedSlug) return true;

      // Match if they are equivalent variants of priority booking
      if ((normalizedSlug == 'member_priority_booking' ||
              normalizedSlug == 'priority_booking') &&
          (normalizedTarget == 'member_priority_booking' ||
              normalizedTarget == 'priority_booking')) {
        return true;
      }

      // Match if they are equivalent variants of special discounts
      if ((normalizedSlug == 'member_special_discounts' ||
              normalizedSlug == 'special_discounts') &&
          (normalizedTarget == 'member_special_discounts' ||
              normalizedTarget == 'special_discounts')) {
        return true;
      }

      return false;
    }

    return activeMembershipPlan?.subscriptionDetails?.any((detail) {
          final slug = detail.membershipNameSlug;
          final planSlug = detail.membershipPlanSlug;
          final status = detail.itemSubscriptionStatus?.trim().toLowerCase();
          final isSlug = isSlugMatch(slug) || isSlugMatch(planSlug);
          return isSlug && status == 'approved';
        }) ??
        false;
  }
}

@JsonSerializable()
class SignInUser {
  @JsonKey(fromJson: _intFromJson)
  final int id;

  @JsonKey(name: 'parent_id', fromJson: _nullableIntFromJson)
  final int? parentId;

  final String firstname;

  final String lastname;

  @JsonKey(name: 'company_name')
  final String? companyName;

  @JsonKey(name: 'company_logo')
  final String? companyLogo;

  final String? designation;

  final String? department;

  final String email;

  @JsonKey(name: 'email_verified_at')
  final String? emailVerifiedAt;

  @JsonKey(name: 'address_id', fromJson: _nullableIntFromJson)
  final int? addressId;

  @JsonKey(name: 'contact_details_id', fromJson: _nullableIntFromJson)
  final int? contactDetailsId;

  @JsonKey(
    name: 'sports_names',
    fromJson: _sportsNamesFromJson,
    toJson: _sportsNamesToJson,
  )
  final String? sportsNames; // JSON string from API (can be null)

  @JsonKey(name: 'user_role')
  final String? userRole;

  @JsonKey(name: 'current_step_no', fromJson: _currentStepFromJson)
  final int? currentStepNo;

  @JsonKey(name: 'subscription_type')
  final String? subscriptionType;

  @JsonKey(name: 'is_active', fromJson: _intFromJson)
  final int isActive;

  @JsonKey(name: 'is_deleted', fromJson: _intFromJson)
  final int isDeleted;

  @JsonKey(name: 'default_date_format')
  final String? defaultDateFormat;

  @JsonKey(name: 'registration_completed_date')
  final String? registrationCompletedDate;

  @JsonKey(name: 'created_at')
  final String createdAt;

  @JsonKey(name: 'updated_at')
  final String updatedAt;

  @JsonKey(name: 'stripe_customer_id')
  final String? stripeCustomerId;

  @JsonKey(name: 'stripe_account_id')
  final String? stripeAccountId;

  @JsonKey(name: 'is_account_onboarding', fromJson: _nullableIntFromJson)
  final int? isAccountOnboarding;

  @JsonKey(name: 'consumption_tax')
  final String? consumptionTax;

  @JsonKey(name: 'financial_year_start')
  final String? financialYearStart;

  @JsonKey(name: 'financial_year_end')
  final String? financialYearEnd;

  @JsonKey(name: 'accept_terms_and_conditions')
  final int? acceptTermsAndConditions;

  @JsonKey(name: 'accepted_date')
  final String? acceptedDate;

  @JsonKey(name: 'terms_last_sent_version')
  final int? termsLastSentVersion;

  @JsonKey(name: 'terms_last_sent_at')
  final String? termsLastSentAt;

  @JsonKey(name: 'terms_accepted_version')
  final int? termsAcceptedVersion;

  @JsonKey(name: 'tax_registration_number')
  final String? taxRegistrationNumber;

  @JsonKey(name: 'applicable_currency')
  final String? applicableCurrency;

  @JsonKey(name: 'feedback_review', fromJson: _nullableStringFromJson)
  final String? feedbackReview;

  @JsonKey(name: 'utilization_below_50_background_color')
  final String? utilizationBelow50BackgroundColor;

  @JsonKey(name: 'utilization_below_50_text_color')
  final String? utilizationBelow50TextColor;

  @JsonKey(name: 'utilization_50_to_75_background_color')
  final String? utilization50To75BackgroundColor;

  @JsonKey(name: 'utilization_50_to_75_text_color')
  final String? utilization50To75TextColor;

  @JsonKey(name: 'utilization_above_75_background_color')
  final String? utilizationAbove75BackgroundColor;

  @JsonKey(name: 'utilization_above_75_text_color')
  final String? utilizationAbove75TextColor;

  @JsonKey(name: 'latitude', fromJson: _nullableStringFromJson)
  final String? latitude;

  @JsonKey(name: 'longitude', fromJson: _nullableStringFromJson)
  final String? longitude;

  SignInUser({
    required this.id,
    this.parentId,
    required this.firstname,
    required this.lastname,
    this.companyName,
    this.companyLogo,
    this.designation,
    this.department,
    required this.email,
    this.emailVerifiedAt,
    this.addressId,
    this.contactDetailsId,
    this.sportsNames,
    this.userRole,
    this.currentStepNo,
    this.subscriptionType,
    required this.isActive,
    required this.isDeleted,
    this.defaultDateFormat,
    this.registrationCompletedDate,
    required this.createdAt,
    required this.updatedAt,
    this.stripeCustomerId,
    this.stripeAccountId,
    this.isAccountOnboarding,
    this.consumptionTax,
    this.financialYearStart,
    this.financialYearEnd,
    this.acceptTermsAndConditions,
    this.acceptedDate,
    this.termsLastSentVersion,
    this.termsLastSentAt,
    this.termsAcceptedVersion,
    this.taxRegistrationNumber,
    this.applicableCurrency,
    this.feedbackReview,
    this.utilizationBelow50BackgroundColor,
    this.utilizationBelow50TextColor,
    this.utilization50To75BackgroundColor,
    this.utilization50To75TextColor,
    this.utilizationAbove75BackgroundColor,
    this.utilizationAbove75TextColor,
    this.latitude,
    this.longitude,
  });

  factory SignInUser.fromJson(Map<String, dynamic> json) =>
      _$SignInUserFromJson(json);

  Map<String, dynamic> toJson() => _$SignInUserToJson(this);

  // Helper functions to convert String to int
  static int _intFromJson(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is num) return value.toInt();
    return 0;
  }

  static String? _nullableStringFromJson(dynamic value) {
    if (value == null) return null;
    return value.toString();
  }

  static int? _nullableIntFromJson(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    if (value is num) return value.toInt();
    return null;
  }

  static int? _currentStepFromJson(dynamic value) {
    if (value is String && value.trim().toLowerCase() == 'end') return 999;
    return _nullableIntFromJson(value);
  }

  /// Backend may return `sports_names` as null, JSON string, or a list.
  /// We store it as a JSON string for compatibility with existing parsing.
  static String? _sportsNamesFromJson(dynamic value) {
    if (value == null) return null;
    if (value is String) return value;
    try {
      return jsonEncode(value);
    } catch (_) {
      return value.toString();
    }
  }

  static dynamic _sportsNamesToJson(String? value) => value;

  /// Get sports names as list (parsed from JSON string)
  List<String> get sportsNamesList {
    try {
      final raw = sportsNames;
      if (raw == null || raw.trim().isEmpty) return [];

      // API returns sports_names as JSON string like "[\"football\", \"basketball\"]"
      // Parse it to List<String>
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
      return [decoded.toString()];
    } catch (e) {
      return [];
    }
  }

  /// Get full name
  String get fullName => '$firstname $lastname';

  /// Convert to UserProfile for consistency
  UserProfile toUserProfile() {
    return UserProfile(
      id: id,
      name: fullName,
      email: email,
      role: userRole,
      phone: null,
      // Not available in sign-in response
      avatar: companyLogo,
      currentStep: currentStepNo,
      subscriptionType: subscriptionType,
      latitude: latitude,
      longitude: longitude,
      stripeAccountId: stripeAccountId,
      isAccountOnboarding: isAccountOnboarding,
    );
  }
}

@JsonSerializable(explicitToJson: true)
class DetailsData {
  @JsonKey(fromJson: _clubFromJson)
  final ClubDetails? club;

  @JsonKey(fromJson: _coachFromJson)
  final CoachDetails? coach;

  @JsonKey(fromJson: _memberFromJson)
  final MemberDetails? member;

  @JsonKey(fromJson: _freelancerFromJson)
  final FreelancerDetails? freelancer;

  @JsonKey(fromJson: _corporateFromJson)
  final CorporateDetails? corporate;

  @JsonKey(fromJson: _merchandizerFromJson)
  final MerchandizerDetails? merchandizer;

  DetailsData({
    this.club,
    this.coach,
    this.member,
    this.freelancer,
    this.corporate,
    this.merchandizer,
  });

  factory DetailsData.fromJson(Map<String, dynamic> json) =>
      _$DetailsDataFromJson(json);

  Map<String, dynamic> toJson() => _$DetailsDataToJson(this);

  static ClubDetails? _clubFromJson(dynamic json) {
    if (json is Map)
      return ClubDetails.fromJson(Map<String, dynamic>.from(json));
    return null;
  }

  static CoachDetails? _coachFromJson(dynamic json) {
    if (json is Map)
      return CoachDetails.fromJson(Map<String, dynamic>.from(json));
    return null;
  }

  static MemberDetails? _memberFromJson(dynamic json) {
    if (json is Map)
      return MemberDetails.fromJson(Map<String, dynamic>.from(json));
    return null;
  }

  static FreelancerDetails? _freelancerFromJson(dynamic json) {
    if (json is Map)
      return FreelancerDetails.fromJson(Map<String, dynamic>.from(json));
    return null;
  }

  static CorporateDetails? _corporateFromJson(dynamic json) {
    if (json is Map)
      return CorporateDetails.fromJson(Map<String, dynamic>.from(json));
    return null;
  }

  static MerchandizerDetails? _merchandizerFromJson(dynamic json) {
    if (json is Map)
      return MerchandizerDetails.fromJson(Map<String, dynamic>.from(json));
    return null;
  }
}

@JsonSerializable(explicitToJson: true)
class ClubDetails {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'club_name')
  final String? clubName;

  @JsonKey(name: 'club_parent_id')
  final int? clubParentId;

  @JsonKey(name: 'no_of_users')
  final int? noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int? isAddressIsSameAsUser;

  @JsonKey(name: 'address_id')
  final int? addressId;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int? isContactDetailsIsSameUser;

  @JsonKey(name: 'contact_details_id')
  final int? contactDetailsId;

  @JsonKey(name: 'sports_is_same_as_user')
  final int? sportsIsSameAsUser;

  @JsonKey(
    name: 'sports_names',
    fromJson: SignInUser._sportsNamesFromJson,
    toJson: SignInUser._sportsNamesToJson,
  )
  final String? sportsNames;

  final String? currency;

  @JsonKey(name: 'subscription_detail_id')
  final int? subscriptionDetailId;

  @JsonKey(name: 'stripe_account_id')
  final String? stripeAccountId;

  @JsonKey(name: 'is_account_onboarding')
  final int? isAccountOnboarding;

  @JsonKey(name: 'club_branch_image')
  final String? clubBranchImage;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'operational_details')
  final List<ClubOperationalDetail>? operationalDetails;

  @JsonKey(name: 'contact_details')
  final ContactDetails? contactDetails;

  final CoachAddress? address;

  final List<ClubBranchDetails>? branches;

  ClubDetails({
    this.id,
    this.userId,
    this.clubName,
    this.clubParentId,
    this.noOfUsers,
    this.isAddressIsSameAsUser,
    this.addressId,
    this.isContactDetailsIsSameUser,
    this.contactDetailsId,
    this.sportsIsSameAsUser,
    this.sportsNames,
    this.currency,
    this.subscriptionDetailId,
    this.stripeAccountId,
    this.isAccountOnboarding,
    this.clubBranchImage,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.operationalDetails,
    this.contactDetails,
    this.address,
    this.branches,
  });

  factory ClubDetails.fromJson(Map<String, dynamic> json) =>
      _$ClubDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$ClubDetailsToJson(this);
}

@JsonSerializable()
class ClubOperationalDetail {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'club_id')
  final int? clubId;

  @JsonKey(name: 'club_branch_id')
  final int? clubBranchId;

  @JsonKey(name: 'open_days')
  final String? openDays;

  @JsonKey(name: 'club_start_time')
  final String? clubStartTime;

  @JsonKey(name: 'club_end_time')
  final String? clubEndTime;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  ClubOperationalDetail({
    this.id,
    this.userId,
    this.clubId,
    this.clubBranchId,
    this.openDays,
    this.clubStartTime,
    this.clubEndTime,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory ClubOperationalDetail.fromJson(Map<String, dynamic> json) =>
      _$ClubOperationalDetailFromJson(json);

  Map<String, dynamic> toJson() => _$ClubOperationalDetailToJson(this);
}

@JsonSerializable(explicitToJson: true)
class ClubBranchDetails extends ClubDetails {
  ClubBranchDetails({
    super.id,
    super.userId,
    super.clubName,
    super.clubParentId,
    super.noOfUsers,
    super.isAddressIsSameAsUser,
    super.addressId,
    super.isContactDetailsIsSameUser,
    super.contactDetailsId,
    super.sportsIsSameAsUser,
    super.sportsNames,
    super.currency,
    super.subscriptionDetailId,
    super.stripeAccountId,
    super.isAccountOnboarding,
    super.clubBranchImage,
    super.isDeleted,
    super.createdAt,
    super.updatedAt,
    super.operationalDetails,
    super.contactDetails,
    super.address,
    super.branches,
  });

  factory ClubBranchDetails.fromJson(Map<String, dynamic> json) {
    final normalized = Map<String, dynamic>.from(json);
    normalized['club_name'] ??= normalized['branch_name'];
    normalized['club_parent_id'] ??= normalized['parent_id'];
    return _$ClubBranchDetailsFromJson(normalized);
  }

  @override
  Map<String, dynamic> toJson() => _$ClubBranchDetailsToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CoachDetails {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'gender_preference')
  final String? genderPreference;

  @JsonKey(name: 'language_spoken')
  final String? languageSpoken;

  final int? distance;

  @JsonKey(name: 'distance_unit')
  final String? distanceUnit;

  @JsonKey(name: 'hourly_session_rate')
  final String? hourlySessionRate;

  final String? currency;

  @JsonKey(name: 'no_of_users')
  final int? noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int? isAddressIsSameAsUser;

  @JsonKey(name: 'address_id')
  final int? addressId;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int? isContactDetailsIsSameUser;

  @JsonKey(name: 'contact_details_id')
  final int? contactDetailsId;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'contact_details')
  final ContactDetails? contactDetails;

  final CoachAddress? address;

  @JsonKey(name: 'experience_levels')
  final List<ExperienceLevel>? experienceLevels;

  final List<CoachClub>? clubs;

  CoachDetails({
    this.id,
    this.userId,
    this.genderPreference,
    this.languageSpoken,
    this.distance,
    this.distanceUnit,
    this.hourlySessionRate,
    this.currency,
    this.noOfUsers,
    this.isAddressIsSameAsUser,
    this.addressId,
    this.isContactDetailsIsSameUser,
    this.contactDetailsId,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.contactDetails,
    this.address,
    this.experienceLevels,
    this.clubs,
  });

  factory CoachDetails.fromJson(Map<String, dynamic> json) =>
      _$CoachDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$CoachDetailsToJson(this);
}

@JsonSerializable()
class ContactDetails {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userID;

  final String? designation;

  final String? department;

  @JsonKey(name: 'office_phone_ext')
  final String? officePhoneExt;

  @JsonKey(name: 'office_phone')
  final String? officePhone;

  @JsonKey(name: 'mobile_phone_ext')
  final String? mobilePhoneExt;

  @JsonKey(name: 'mobile_phone')
  final String? mobilePhone;

  @JsonKey(name: 'fax_code_ext')
  final dynamic faxCodeExt;

  @JsonKey(name: 'fax_number')
  final dynamic faxNumber;

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  ContactDetails({
    this.id,
    this.userID,
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.faxCodeExt,
    this.faxNumber,
    this.companyWebsite,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory ContactDetails.fromJson(Map<String, dynamic> json) =>
      _$ContactDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$ContactDetailsToJson(this);
}

@JsonSerializable()
class CoachAddress {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'zip_code')
  final String? zipCode;

  final String? city;

  final String? state;

  final String? country;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  @JsonKey(name: 'address_line_1')
  final String? addressLine1;

  @JsonKey(name: 'address_line_2')
  final String? addressLine2;

  @JsonKey(name: 'address_line_3')
  final dynamic addressLine3;

  final String? latitude;
  final String? longitude;

  @JsonKey(name: 'is_deleted', fromJson: _nullableStringFromJson)
  final String? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  CoachAddress({
    this.id,
    this.userId,
    this.zipCode,
    this.city,
    this.state,
    this.country,
    this.timeZone,
    this.addressLine1,
    this.addressLine2,
    this.addressLine3,
    this.latitude,
    this.longitude,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory CoachAddress.fromJson(Map<String, dynamic> json) =>
      _$CoachAddressFromJson(json);

  Map<String, dynamic> toJson() => _$CoachAddressToJson(this);
}

@JsonSerializable()
class ExperienceLevel {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'coach_id')
  final int? coachId;

  @JsonKey(name: 'exp_level_name')
  final String? expLevelName;

  @JsonKey(name: 'certi_filename')
  final String? certiFilename;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  ExperienceLevel({
    this.id,
    this.userId,
    this.coachId,
    this.expLevelName,
    this.certiFilename,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory ExperienceLevel.fromJson(Map<String, dynamic> json) =>
      _$ExperienceLevelFromJson(json);

  Map<String, dynamic> toJson() => _$ExperienceLevelToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CoachClub {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'coach_id')
  final int? coachId;

  @JsonKey(name: 'club_id')
  final int? clubId;

  @JsonKey(name: 'sport_type')
  final String? sportType;

  @JsonKey(name: 'subscription_detail_id')
  final int? subscriptionDetailId;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'service_days')
  final List<ServiceDay>? serviceDays;

  CoachClub({
    this.id,
    this.userId,
    this.coachId,
    this.clubId,
    this.sportType,
    this.subscriptionDetailId,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.serviceDays,
  });

  factory CoachClub.fromJson(Map<String, dynamic> json) =>
      _$CoachClubFromJson(json);

  Map<String, dynamic> toJson() => _$CoachClubToJson(this);
}

@JsonSerializable()
class ServiceDay {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'coach_id')
  final int? coachId;

  @JsonKey(name: 'coach_club_id')
  final int? coachClubId;

  @JsonKey(name: 'service_days')
  final String? serviceDays;

  @JsonKey(name: 'service_start_time')
  final String? serviceStartTime;

  @JsonKey(name: 'service_end_time')
  final String? serviceEndTime;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  ServiceDay({
    this.id,
    this.userId,
    this.coachId,
    this.coachClubId,
    this.serviceDays,
    this.serviceStartTime,
    this.serviceEndTime,
    this.createdAt,
    this.updatedAt,
  });

  factory ServiceDay.fromJson(Map<String, dynamic> json) =>
      _$ServiceDayFromJson(json);

  Map<String, dynamic> toJson() => _$ServiceDayToJson(this);
}

@JsonSerializable(explicitToJson: true)
class ActiveMembershipPlan {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'subscription_start_date')
  final String? subscriptionStartDate;

  @JsonKey(name: 'subscription_end_date')
  final String? subscriptionEndDate;

  @JsonKey(name: 'total_net_amount')
  final String? totalNetAmount;

  @JsonKey(name: 'discount_amount')
  final String? discountAmount;

  @JsonKey(name: 'referal_discount_amount')
  final String? referalDiscountAmount;

  @JsonKey(name: 'grand_total_amount_excluding_tax')
  final String? grandTotalAmountExcludingTax;

  @JsonKey(name: 'consumption_tax_percent')
  final String? consumptionTaxPercent;

  @JsonKey(name: 'consumption_tax_amount')
  final String? consumptionTaxAmount;

  @JsonKey(name: 'total_amount_including_tax')
  final String? totalAmountIncludingTax;

  @JsonKey(name: 'payment_method')
  final String? paymentMethod;

  @JsonKey(name: 'reference_number')
  final String? referenceNumber;

  @JsonKey(name: 'payment_receipt_image')
  final String? paymentReceiptImage;

  @JsonKey(name: 'subscription_details', fromJson: _subscriptionDetailsFromJson)
  final List<SignInSubscriptionDetail>? subscriptionDetails;

  @JsonKey(
    name: 'subscribed_membership_plans',
    fromJson: _subscribedPlansFromJson,
  )
  final List<SignInSubscriptionDetail>? subscribedMembershipPlans;

  @JsonKey(
    name: 'available_membership_plans',
    fromJson: _membershipPlanDetailsAsPerUserRoleFromJson,
  )
  final List<MembershipPlanDetails>? availableMembershipPlans;

  @JsonKey(name: 'payment_details', fromJson: _paymentDetailsFromJson)
  final Map<String, dynamic>? paymentDetails;

  @JsonKey(name: 'subscription_status')
  final String? subscriptionStatus;

  @JsonKey(name: 'rejected_reason')
  final dynamic rejectedReason;

  @JsonKey(name: 'rejected_by')
  final dynamic rejectedBy;

  @JsonKey(name: 'stripe_subscription_id')
  final String? stripeSubscriptionId;

  @JsonKey(name: 'paypal_subscription_id')
  final dynamic paypalSubscriptionId;

  @JsonKey(name: 'payment_status')
  final String? paymentStatus;

  @JsonKey(name: 'payment_date')
  final String? paymentDate;

  @JsonKey(name: 'is_deleted', fromJson: _nullableStringFromJson)
  final String? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  ActiveMembershipPlan({
    this.id,
    this.userId,
    this.subscriptionStartDate,
    this.subscriptionEndDate,
    this.totalNetAmount,
    this.discountAmount,
    this.referalDiscountAmount,
    this.grandTotalAmountExcludingTax,
    this.consumptionTaxPercent,
    this.consumptionTaxAmount,
    this.totalAmountIncludingTax,
    this.paymentMethod,
    this.referenceNumber,
    this.paymentReceiptImage,
    this.subscriptionDetails,
    this.subscribedMembershipPlans,
    this.availableMembershipPlans,
    this.paymentDetails,
    this.subscriptionStatus,
    this.rejectedReason,
    this.rejectedBy,
    this.stripeSubscriptionId,
    this.paypalSubscriptionId,
    this.paymentStatus,
    this.paymentDate,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory ActiveMembershipPlan.fromJson(Map<String, dynamic> json) =>
      _$ActiveMembershipPlanFromJson(json);

  Map<String, dynamic> toJson() => _$ActiveMembershipPlanToJson(this);

  static Map<String, dynamic>? _paymentDetailsFromJson(dynamic value) {
    if (value == null) return null;

    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is String) {
      try {
        return jsonDecode(value) as Map<String, dynamic>;
      } catch (_) {
        return null;
      }
    }

    return null;
  }
}

@JsonSerializable(explicitToJson: true)
class SignInSubscriptionDetail {
  final int id;

  @JsonKey(name: 'subscription_id')
  final int? subscriptionId;

  @JsonKey(name: 'membership_name_slug')
  final String? membershipNameSlug;

  @JsonKey(name: 'subscription_amount')
  final String? subscriptionAmount;

  @JsonKey(name: 'item_qty')
  final int? itemQty;

  @JsonKey(name: 'net_total_amount')
  final String? netTotalAmount;

  @JsonKey(name: 'item_subscription_status')
  final String? itemSubscriptionStatus;

  @JsonKey(name: 'membership_plan_id')
  final int? membershipPlanId;

  @JsonKey(name: 'membership_plan_name')
  final String? membershipPlanName;

  @JsonKey(name: 'membership_plan_slug')
  final String? membershipPlanSlug;

  @JsonKey(name: 'membership_plan_user_role')
  final String? membershipPlanUserRole;

  @JsonKey(name: 'membership_plan_icon_name')
  final String? membershipPlanIconName;

  @JsonKey(name: 'membership_plan_service_type')
  final String? membershipPlanServiceType;

  final MembershipPlanDetails? membershipPlanDetails;

  SignInSubscriptionDetail({
    required this.id,
    this.subscriptionId,
    this.membershipNameSlug,
    this.subscriptionAmount,
    this.itemQty,
    this.netTotalAmount,
    this.itemSubscriptionStatus,
    this.membershipPlanId,
    this.membershipPlanName,
    this.membershipPlanSlug,
    this.membershipPlanUserRole,
    this.membershipPlanIconName,
    this.membershipPlanServiceType,
    this.membershipPlanDetails,
  });

  factory SignInSubscriptionDetail.fromJson(Map<String, dynamic> json) =>
      _$SignInSubscriptionDetailFromJson(json);

  Map<String, dynamic> toJson() => _$SignInSubscriptionDetailToJson(this);
}

String? _nullableStringFromJson(dynamic value) => value?.toString();

List<SignInSubscriptionDetail>? _subscriptionDetailsFromJson(dynamic json) {
  if (json == null) return null;
  if (json is List) {
    return json
        .map(
          (e) => SignInSubscriptionDetail.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }
  if (json is String) {
    if (json.trim().isEmpty) return <SignInSubscriptionDetail>[];
    try {
      final decoded = jsonDecode(json);
      if (decoded is List) {
        return decoded
            .map(
              (e) =>
                  SignInSubscriptionDetail.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      }
    } catch (_) {}
  }
  return null;
}

List<SignInSubscriptionDetail>? _subscribedPlansFromJson(dynamic json) {
  return _subscriptionDetailsFromJson(json);
}

List<MembershipPlanDetails>? _membershipPlanDetailsAsPerUserRoleFromJson(
  dynamic json,
) {
  if (json == null) return null;
  if (json is List) {
    return json
        .map((e) => MembershipPlanDetails.fromJson(e as Map<String, dynamic>))
        .toList();
  }
  if (json is String) {
    if (json.trim().isEmpty) return <MembershipPlanDetails>[];
    try {
      final decoded = jsonDecode(json);
      if (decoded is List) {
        return decoded
            .map(
              (e) => MembershipPlanDetails.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      }
    } catch (_) {}
  }
  return null;
}

@JsonSerializable(explicitToJson: true)
class MemberDetails {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'employer_id')
  final int? employerId;

  @JsonKey(name: 'preferred_club')
  final List<MemberPreferredClub>? preferredClub;

  @JsonKey(name: 'is_employer_support_health_benefits')
  final int? isEmployerSupportHealthBenefits;

  @JsonKey(name: 'employer_name')
  final String? employerName;

  @JsonKey(name: 'hr_firstname')
  final String? hrFirstname;

  @JsonKey(name: 'hr_lastname')
  final String? hrLastname;

  @JsonKey(name: 'hr_emailid')
  final String? hrEmailid;

  @JsonKey(name: 'hr_designation')
  final String? hrDesignation;

  @JsonKey(name: 'hr_department')
  final String? hrDepartment;

  @JsonKey(name: 'contact_details_id')
  final int? contactDetailsId;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'practice_plans')
  final List<MemberPracticePlan>? practicePlans;

  @JsonKey(name: 'contact_details')
  final ContactDetails? contactDetails;

  @JsonKey(name: 'family_members')
  final List<FamilyMember>? familyMembers;

  MemberDetails({
    this.id,
    this.userId,
    this.employerId,
    this.preferredClub,
    this.isEmployerSupportHealthBenefits,
    this.employerName,
    this.hrFirstname,
    this.hrLastname,
    this.hrEmailid,
    this.hrDesignation,
    this.hrDepartment,
    this.contactDetailsId,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.practicePlans,
    this.contactDetails,
    this.familyMembers,
  });

  factory MemberDetails.fromJson(Map<String, dynamic> json) =>
      _$MemberDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$MemberDetailsToJson(this);
}

@JsonSerializable()
class MemberPreferredClub {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'member_id')
  final int? memberId;

  @JsonKey(name: 'member_family_id')
  final int? memberFamilyId;

  @JsonKey(name: 'club_id')
  final int? clubId;

  @JsonKey(name: 'subscription_detail_id')
  final int? subscriptionDetailId;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  MemberPreferredClub({
    this.id,
    this.userId,
    this.memberId,
    this.memberFamilyId,
    this.clubId,
    this.subscriptionDetailId,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory MemberPreferredClub.fromJson(Map<String, dynamic> json) =>
      _$MemberPreferredClubFromJson(json);

  Map<String, dynamic> toJson() => _$MemberPreferredClubToJson(this);
}

@JsonSerializable()
class MemberPracticePlan {
  @JsonKey(name: 'practice_day')
  final String? practiceDay;

  @JsonKey(name: 'practice_start_time')
  final String? practiceStartTime;

  @JsonKey(name: 'practice_end_time')
  final String? practiceEndTime;

  MemberPracticePlan({
    this.practiceDay,
    this.practiceStartTime,
    this.practiceEndTime,
  });

  factory MemberPracticePlan.fromJson(Map<String, dynamic> json) =>
      _$MemberPracticePlanFromJson(json);

  Map<String, dynamic> toJson() => _$MemberPracticePlanToJson(this);
}

@JsonSerializable(explicitToJson: true)
class FamilyMember {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'member_id')
  final int? memberId;

  final String? firstname;
  final String? lastname;
  final String? email;
  final String? dob;
  final String? gender;

  @JsonKey(name: 'mobile_phone_ext')
  final String? mobilePhoneExt;

  @JsonKey(name: 'mobile_phone')
  final String? mobilePhone;

  @JsonKey(name: 'membership_type')
  final String? membershipType;

  @JsonKey(name: 'sports_interested_in')
  final String? sportsInterestedIn;

  @JsonKey(name: 'skill_level_id')
  final int? skillLevelId;

  @JsonKey(name: 'language_spoken')
  final String? languageSpoken;

  @JsonKey(name: 'medical_notes')
  final String? medicalNotes;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int? isAddressIsSameAsUser;

  @JsonKey(name: 'address_id')
  final int? addressId;

  @JsonKey(name: 'is_practice_plan_same_main_member')
  final int? isPracticePlanSameMainMember;

  @JsonKey(name: 'is_preferred_clubs_same_main_member')
  final int? isPreferredClubsSameMainMember;

  @JsonKey(name: 'preferred_club')
  final List<MemberPreferredClub>? preferredClub;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'practice_plans')
  final List<MemberPracticePlan>? practicePlans;

  final CoachAddress? address;

  FamilyMember({
    this.id,
    this.userId,
    this.memberId,
    this.firstname,
    this.lastname,
    this.email,
    this.dob,
    this.gender,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.membershipType,
    this.sportsInterestedIn,
    this.skillLevelId,
    this.languageSpoken,
    this.medicalNotes,
    this.isAddressIsSameAsUser,
    this.addressId,
    this.isPracticePlanSameMainMember,
    this.isPreferredClubsSameMainMember,
    this.preferredClub,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.practicePlans,
    this.address,
  });

  factory FamilyMember.fromJson(Map<String, dynamic> json) =>
      _$FamilyMemberFromJson(json);

  Map<String, dynamic> toJson() => _$FamilyMemberToJson(this);

  List<String> get sportsInterestedInList {
    try {
      final raw = sportsInterestedIn;
      if (raw == null || raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList();
      }
      return [decoded.toString()];
    } catch (_) {
      return [];
    }
  }
}

@JsonSerializable()
class FreelancerClub {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'club_id')
  final int? clubId;

  @JsonKey(name: 'subscription_detail_id')
  final int? subscriptionDetailId;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  FreelancerClub({
    this.id,
    this.userId,
    this.clubId,
    this.subscriptionDetailId,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory FreelancerClub.fromJson(Map<String, dynamic> json) =>
      _$FreelancerClubFromJson(json);

  Map<String, dynamic> toJson() => _$FreelancerClubToJson(this);
}

@JsonSerializable(explicitToJson: true)
class FreelancerDetails {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'no_of_users')
  final int? noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int? isAddressIsSameAsUser;

  @JsonKey(name: 'address_id')
  final int? addressId;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int? isContactDetailsIsSameUser;

  @JsonKey(name: 'contact_details_id')
  final int? contactDetailsId;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'contact_details')
  final ContactDetails? contactDetails;

  final CoachAddress? address;

  final List<FreelancerClub>? clubs;

  FreelancerDetails({
    this.id,
    this.userId,
    this.noOfUsers,
    this.isAddressIsSameAsUser,
    this.addressId,
    this.isContactDetailsIsSameUser,
    this.contactDetailsId,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.contactDetails,
    this.address,
    this.clubs,
  });

  factory FreelancerDetails.fromJson(Map<String, dynamic> json) =>
      _$FreelancerDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$FreelancerDetailsToJson(this);
}

@JsonSerializable(explicitToJson: true)
class CorporateDetails {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'employer_name')
  final String? employerName;

  @JsonKey(name: 'hr_firstname')
  final String? hrFirstname;

  @JsonKey(name: 'hr_lastname')
  final String? hrLastname;

  @JsonKey(name: 'hr_emailid')
  final String? hrEmailid;

  @JsonKey(name: 'invoice_type')
  final int? invoiceType;

  @JsonKey(name: 'is_allowed_family_members')
  final int? isAllowedFamilyMembers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int? isAddressIsSameAsUser;

  @JsonKey(name: 'address_id')
  final int? addressId;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int? isContactDetailsIsSameUser;

  @JsonKey(name: 'contact_details_id')
  final int? contactDetailsId;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'contact_details')
  final ContactDetails? contactDetails;

  final CoachAddress? address;

  CorporateDetails({
    this.id,
    this.userId,
    this.employerName,
    this.hrFirstname,
    this.hrLastname,
    this.hrEmailid,
    this.invoiceType,
    this.isAllowedFamilyMembers,
    this.isAddressIsSameAsUser,
    this.addressId,
    this.isContactDetailsIsSameUser,
    this.contactDetailsId,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.contactDetails,
    this.address,
  });

  factory CorporateDetails.fromJson(Map<String, dynamic> json) =>
      _$CorporateDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$CorporateDetailsToJson(this);
}

@JsonSerializable()
class MerchandizerPreferredClub {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'club_id')
  final int? clubId;

  @JsonKey(name: 'subscription_detail_id')
  final int? subscriptionDetailId;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  MerchandizerPreferredClub({
    this.id,
    this.userId,
    this.clubId,
    this.subscriptionDetailId,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory MerchandizerPreferredClub.fromJson(Map<String, dynamic> json) =>
      _$MerchandizerPreferredClubFromJson(json);

  Map<String, dynamic> toJson() => _$MerchandizerPreferredClubToJson(this);
}

@JsonSerializable(explicitToJson: true)
class MerchandizerDetails {
  final int? id;

  @JsonKey(name: 'user_id')
  final int? userId;

  @JsonKey(name: 'parent_id')
  final int? parentId;

  @JsonKey(name: 'branch_name')
  final String? branchName;

  @JsonKey(name: 'no_of_users')
  final int? noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int? isAddressIsSameAsUser;

  @JsonKey(name: 'address_id')
  final int? addressId;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int? isContactDetailsIsSameUser;

  @JsonKey(
    name: 'sports_names',
    fromJson: SignInUser._sportsNamesFromJson,
    toJson: SignInUser._sportsNamesToJson,
  )
  final String? sportsNames;

  @JsonKey(name: 'contact_details_id')
  final int? contactDetailsId;

  @JsonKey(name: 'subscription_detail_id')
  final int? subscriptionDetailId;

  @JsonKey(name: 'is_deleted')
  final int? isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'preferred_club')
  final List<MerchandizerPreferredClub>? preferredClub;

  @JsonKey(name: 'contact_details')
  final ContactDetails? contactDetails;

  final CoachAddress? address;

  final List<MerchandizerBranchData>? branches;

  MerchandizerDetails({
    this.id,
    this.userId,
    this.parentId,
    this.branchName,
    this.noOfUsers,
    this.isAddressIsSameAsUser,
    this.addressId,
    this.isContactDetailsIsSameUser,
    this.sportsNames,
    this.contactDetailsId,
    this.subscriptionDetailId,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.preferredClub,
    this.contactDetails,
    this.address,
    this.branches,
  });

  factory MerchandizerDetails.fromJson(Map<String, dynamic> json) =>
      _$MerchandizerDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$MerchandizerDetailsToJson(this);
}

@JsonSerializable(explicitToJson: true)
class FreeTrial {
  @JsonKey(name: 'is_active', fromJson: _boolFromJson)
  final bool? isActive;

  @JsonKey(name: 'remaining_days', fromJson: _intFromJson)
  final int? remainingDays;

  @JsonKey(name: 'end_date')
  final String? endDate;

  @JsonKey(name: 'has_used_trial', fromJson: _boolFromJson)
  final bool? hasUsedTrial;

  FreeTrial({
    this.isActive,
    this.remainingDays,
    this.endDate,
    this.hasUsedTrial,
  });

  factory FreeTrial.fromJson(Map<String, dynamic> json) =>
      _$FreeTrialFromJson(json);

  Map<String, dynamic> toJson() => _$FreeTrialToJson(this);

  static bool? _boolFromJson(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) {
      final s = value.trim().toLowerCase();
      return s == 'true' || s == '1';
    }
    return null;
  }

  static int? _intFromJson(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    if (value is num) return value.toInt();
    return null;
  }
}

DateTime? _parseFlexibleDate(String? value) {
  if (value == null || value.trim().isEmpty) return null;
  try {
    return DateTime.parse(value);
  } catch (_) {}

  final clean = value.trim();
  final separator = clean.contains('-')
      ? '-'
      : (clean.contains('/') ? '/' : null);
  if (separator != null) {
    final parts = clean.split(separator);
    if (parts.length == 3) {
      final p0 = int.tryParse(parts[0]);
      final p1 = int.tryParse(parts[1]);
      final p2 = int.tryParse(parts[2]);
      if (p0 != null && p1 != null && p2 != null) {
        if (parts[2].length == 4) {
          // DD-MM-YYYY or MM-DD-YYYY where p2 is Year
          final year = p2;
          final month = p1;
          final day = p0;
          if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
            return DateTime(year, month, day);
          }
        } else if (parts[0].length == 4) {
          // YYYY-MM-DD or YYYY-DD-MM where p0 is Year
          final year = p0;
          final month = p1;
          final day = p2;
          if (month >= 1 && month <= 12 && day >= 1 && day <= 31) {
            return DateTime(year, month, day);
          }
        }
      }
    }
  }
  return null;
}

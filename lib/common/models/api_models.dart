// API Models for Smart Sports App
// Using json_serializable for code generation

import 'dart:convert';

import 'package:json_annotation/json_annotation.dart';

part 'api_models.g.dart'; // Generated file

// Authentication Models
@JsonSerializable()
class SignInRequest {
  final String email;
  final String password;

  @JsonKey(name: 'keepMeLoggedIn')
  final String keepMeLoggedIn; // API expects string "true" or "false"

  SignInRequest({
    required this.email,
    required this.password,
    this.keepMeLoggedIn = 'false',
  });

  factory SignInRequest.fromJson(Map<String, dynamic> json) =>
      _$SignInRequestFromJson(json);

  Map<String, dynamic> toJson() => _$SignInRequestToJson(this);
}

@JsonSerializable()
class SignUpRequest {
  @JsonKey(name: 'firstname')
  final String firstName;

  @JsonKey(name: 'lastname')
  final String lastName;

  final String email;
  final String password;

  @JsonKey(name: 'sports_names')
  final List<String> sportsNames;

  @JsonKey(name: 'zip_code')
  final String? zipCode;

  final String? city;
  final String? state;
  final String? country;

  @JsonKey(name: 'address_line_1')
  final String? addressLine1;

  @JsonKey(name: 'address_line_2')
  final String? addressLine2;

  @JsonKey(name: 'office_phone_ext')
  final String? officePhoneExt;

  @JsonKey(name: 'office_phone')
  final String? officePhone;

  @JsonKey(name: 'mobile_phone_ext')
  final String? mobilePhoneExt;

  @JsonKey(name: 'mobile_phone')
  final String? mobilePhone;

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  @JsonKey(name: 'default_date_format')
  final String? defaultDateFormat;

  @JsonKey(name: 'accept_terms_and_conditions')
  final bool acceptTermsAndConditions;

  SignUpRequest({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.password,
    required this.sportsNames,
    this.zipCode,
    this.city,
    this.state,
    this.country,
    this.addressLine1,
    this.addressLine2,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    this.timeZone,
    this.defaultDateFormat,
    this.acceptTermsAndConditions = false,
  });

  factory SignUpRequest.fromJson(Map<String, dynamic> json) =>
      _$SignUpRequestFromJson(json);

  Map<String, dynamic> toJson() => _$SignUpRequestToJson(this);
}

@JsonSerializable()
class SignUpResponse {
  @JsonKey(name: 'access_token')
  final String accessToken;

  @JsonKey(name: 'token_type')
  final String tokenType;

  @JsonKey(name: 'user_id', fromJson: _intFromJson)
  final int userId;

  final SignUpUser user;

  // Helper function to convert String to int
  static int _intFromJson(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is num) return value.toInt();
    return 0;
  }

  SignUpResponse({
    required this.accessToken,
    required this.tokenType,
    required this.userId,
    required this.user,
  });

  factory SignUpResponse.fromJson(Map<String, dynamic> json) =>
      _$SignUpResponseFromJson(json);

  Map<String, dynamic> toJson() => _$SignUpResponseToJson(this);

  /// Get token for authentication (access_token)
  String get token => accessToken;
}

@JsonSerializable()
class SignUpUser {
  @JsonKey(name: 'firstname')
  final String firstName;

  @JsonKey(name: 'lastname')
  final String lastName;

  final String email;

  @JsonKey(name: 'sports_names')
  final String sportsNames; // JSON string from API

  @JsonKey(name: 'is_active', fromJson: _intFromJson)
  final int isActive;

  @JsonKey(name: 'is_deleted', fromJson: _intFromJson)
  final int isDeleted;

  @JsonKey(name: 'updated_at')
  final String updatedAt;

  @JsonKey(name: 'created_at')
  final String createdAt;

  @JsonKey(fromJson: _intFromJson)
  final int id;

  // Helper function to convert String to int
  static int _intFromJson(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is num) return value.toInt();
    return 0;
  }

  /// Get sports names as list (parsed from JSON string)
  List<String> get sportsNamesList {
    try {
      // API returns sports_names as JSON string like "[\"football\",\"basketball\"]"
      // Parse it to List<String>
      final decoded = jsonDecode(sportsNames) as List;
      return decoded.map((e) => e.toString()).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get full name
  String get fullName => '$firstName $lastName';

  SignUpUser({
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.sportsNames,
    required this.isActive,
    required this.isDeleted,
    required this.updatedAt,
    required this.createdAt,
    required this.id,
  });

  factory SignUpUser.fromJson(Map<String, dynamic> json) =>
      _$SignUpUserFromJson(json);

  Map<String, dynamic> toJson() => _$SignUpUserToJson(this);
}

@JsonSerializable()
class StoreFCMRequest {
  @JsonKey(name: 'user_id')
  final String userId;
  @JsonKey(name: 'device_id')
  final String deviceId;
  @JsonKey(name: 'fcm_token')
  final String fcmToken;

  StoreFCMRequest({
    required this.userId,
    required this.deviceId,
    required this.fcmToken,
  });

  factory StoreFCMRequest.fromJson(Map<String, dynamic> json) =>
      _$StoreFCMRequestFromJson(json);

  Map<String, dynamic> toJson() => _$StoreFCMRequestToJson(this);
}

@JsonSerializable()
class StoreFCM {
  @JsonKey(name: 'success')
  final bool? success;
  @JsonKey(name: 'message')
  final String? message;
  @JsonKey(name: 'data')
  final StoreFCMData? data;

  StoreFCM({this.success, this.message, this.data});

  factory StoreFCM.fromJson(Map<String, dynamic> json) =>
      _$StoreFCMFromJson(json);

  Map<String, dynamic> toJson() => _$StoreFCMToJson(this);
}

@JsonSerializable()
class StoreFCMData {
  @JsonKey(name: 'user_id')
  dynamic userId;
  @JsonKey(name: 'device_id')
  dynamic deviceId;
  @JsonKey(name: 'fcm_token')
  String? fcmToken;
  @JsonKey(name: 'deleted_at')
  dynamic deletedAt;
  @JsonKey(name: 'updated_at')
  String? updatedAt;
  @JsonKey(name: 'created_at')
  String? createdAt;
  @JsonKey(name: 'id')
  int? id;

  StoreFCMData({
    this.userId,
    this.deviceId,
    this.fcmToken,
    this.deletedAt,
    this.updatedAt,
    this.createdAt,
    this.id,
  });

  factory StoreFCMData.fromJson(Map<String, dynamic> json) =>
      _$StoreFCMDataFromJson(json);

  Map<String, dynamic> toJson() => _$StoreFCMDataToJson(this);
}

class PreferClubItem {
  final int? memberClubId;
  final int? clubId;
  final String? clubName;
  final List<String> sportsNames;

  PreferClubItem({
    this.memberClubId,
    this.clubId,
    this.clubName,
    this.sportsNames = const [],
  });

  factory PreferClubItem.fromJson(Map<String, dynamic> json) {
    return PreferClubItem(
      memberClubId: UserProfile._nullableIntFromJson(json['member_club_id']),
      clubId: UserProfile._nullableIntFromJson(json['club_id']),
      clubName: json['club_name']?.toString(),
      sportsNames:
          (json['sports_names'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'member_club_id': memberClubId,
    'club_id': clubId,
    'club_name': clubName,
    'sports_names': sportsNames,
  };
}

class PracticePlanItem {
  final int? practicePlanId;
  final String? practiceDay;
  final String? practiceStartTime;
  final String? practiceEndTime;

  PracticePlanItem({
    this.practicePlanId,
    this.practiceDay,
    this.practiceStartTime,
    this.practiceEndTime,
  });

  factory PracticePlanItem.fromJson(Map<String, dynamic> json) {
    return PracticePlanItem(
      practicePlanId: UserProfile._nullableIntFromJson(
        json['practice_plan_id'],
      ),
      practiceDay: json['practice_day']?.toString(),
      practiceStartTime: json['practice_start_time']?.toString(),
      practiceEndTime: json['practice_end_time']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'practice_plan_id': practicePlanId,
    'practice_day': practiceDay,
    'practice_start_time': practiceStartTime,
    'practice_end_time': practiceEndTime,
  };
}

@JsonSerializable()
class UserProfile {
  final int id;
  final String name;
  final String email;
  final String? role;
  final String? phone;
  final String? avatar;

  final int? currentStep;

  // Optional fields from Profile API (GET user-profile) for edit/display
  final String? firstname;
  final String? lastname;
  @JsonKey(name: 'address_line_1')
  final String? addressLine1;
  @JsonKey(name: 'address_line_2')
  final String? addressLine2;
  @JsonKey(name: 'address_line_3')
  final String? addressLine3;
  final String? city;
  final String? state;
  @JsonKey(name: 'zip_code')
  final String? zipCode;
  final String? country;
  @JsonKey(name: 'sports_names')
  final List<String>? sportsNames;

  // Optional fields from Profile API (update-profile body / extended GET)
  @JsonKey(name: 'company_name')
  final String? companyName;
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
  final String? faxCodeExt;
  @JsonKey(name: 'fax_number')
  final String? faxNumber;
  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'invoice_type')
  final int? invoiceType;

  @JsonKey(name: 'is_allowed_family_members')
  final int? isAllowedFamilyMembers;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  @JsonKey(name: 'company_logo_url')
  final String? companyLogoUrl;

  @JsonKey(name: 'default_date_format')
  final String? defaultDateFormat;

  @JsonKey(name: 'subscription_type')
  final String? subscriptionType;

  @JsonKey(name: 'employer_name')
  final String? employerName;

  @JsonKey(name: 'hr_firstname')
  final String? hrFirstname;

  @JsonKey(name: 'hr_lastname')
  final String? hrLastname;

  @JsonKey(name: 'hr_emailid')
  final String? hrEmailid;

  @JsonKey(name: 'is_employer_support_health_benefits')
  final int? isEmployerSupportHealthBenefits;

  @JsonKey(name: 'employer_id')
  final int? employerId;

  @JsonKey(name: 'prefer_clubs')
  final List<PreferClubItem>? preferClubs;

  @JsonKey(name: 'practice_plans')
  final List<PracticePlanItem>? practicePlans;

  @JsonKey(name: 'contact_date')
  final String? contactDate;

  @JsonKey(name: 'gender_preference')
  final String? genderPreference;

  @JsonKey(name: 'language_spoken')
  final String? languageSpoken;

  final String? distance;

  @JsonKey(name: 'distance_unit')
  final String? distanceUnit;

  @JsonKey(name: 'hourly_session_rate')
  final String? hourlySessionRate;

  final String? currency;


  final String? latitude;
  final String? longitude;

  @JsonKey(name: 'stripe_account_id')
  final String? stripeAccountId;

  @JsonKey(name: 'is_account_onboarding')
  final int? isAccountOnboarding;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.role,
    this.phone,
    this.avatar,
    this.currentStep,
    this.firstname,
    this.lastname,
    this.addressLine1,
    this.addressLine2,
    this.addressLine3,
    this.city,
    this.state,
    this.zipCode,
    this.country,
    this.sportsNames,
    this.companyName,
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.faxCodeExt,
    this.faxNumber,
    this.companyWebsite,
    this.invoiceType,
    this.isAllowedFamilyMembers,
    this.timeZone,
    this.companyLogoUrl,
    this.defaultDateFormat,
    this.subscriptionType,
    this.employerName,
    this.hrFirstname,
    this.hrLastname,
    this.hrEmailid,
    this.isEmployerSupportHealthBenefits,
    this.employerId,
    this.preferClubs,
    this.practicePlans,
    this.contactDate,
    this.latitude,
    this.longitude,
    this.stripeAccountId,
    this.isAccountOnboarding,
    this.genderPreference,
    this.languageSpoken,
    this.distance,
    this.distanceUnit,
    this.hourlySessionRate,
    this.currency,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final first = json['firstname']?.toString() ?? '';
    final last = json['lastname']?.toString() ?? '';
    final nameFromParts = '$first $last'.trim();
    final name =
        json['name']?.toString() ??
        (nameFromParts.isNotEmpty
            ? nameFromParts
            : (json['firstname']?.toString() ?? ''));
    return UserProfile(
      id: _intFromJson(json['id']),
      name: name,
      email: json['email']?.toString() ?? json['login_email']?.toString() ?? '',
      role: json['role']?.toString() ?? json['user_role']?.toString(),
      phone: json['phone']?.toString() ?? json['mobile_phone']?.toString(),
      avatar: json['avatar']?.toString() ?? json['company_logo']?.toString(),
      currentStep: _currentStepFromJson(
        json['current_step'] ?? json['current_step_no'],
      ),
      firstname: json['firstname']?.toString(),
      lastname: json['lastname']?.toString(),
      addressLine1: json['address_line_1']?.toString(),
      addressLine2: json['address_line_2']?.toString(),
      addressLine3: json['address_line_3']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      zipCode: json['zip_code']?.toString(),
      country: json['country']?.toString(),
      sportsNames: (json['sports_names'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      companyName: json['company_name']?.toString(),
      designation: json['designation']?.toString(),
      department: json['department']?.toString(),
      officePhoneExt: json['office_phone_ext']?.toString(),
      officePhone: json['office_phone']?.toString(),
      mobilePhoneExt: json['mobile_phone_ext']?.toString(),
      mobilePhone: json['mobile_phone']?.toString(),
      faxCodeExt: json['fax_code_ext']?.toString(),
      faxNumber: json['fax_number']?.toString(),
      companyWebsite: json['company_website']?.toString(),
      invoiceType: _nullableIntFromJson(json['invoice_type']),
      isAllowedFamilyMembers: _nullableIntFromJson(
        json['is_allowed_family_members'],
      ),
      timeZone: json['time_zone']?.toString(),
      companyLogoUrl: json['company_logo_url']?.toString(),
      defaultDateFormat: json['default_date_format']?.toString(),
      subscriptionType: json['subscription_type']?.toString(),
      employerName: json['employer_name']?.toString(),
      hrFirstname: json['hr_firstname']?.toString(),
      hrLastname: json['hr_lastname']?.toString(),
      hrEmailid: json['hr_emailid']?.toString(),
      isEmployerSupportHealthBenefits: _nullableIntFromJson(
        json['is_employer_support_health_benefits'],
      ),
      employerId: _nullableIntFromJson(json['employer_id']),
      preferClubs: (json['prefer_clubs'] is List)
          ? (json['prefer_clubs'] as List)
                .map(
                  (e) => PreferClubItem.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : (json['preferred_clubs'] is List)
          ? (json['preferred_clubs'] as List)
                .map(
                  (e) => PreferClubItem.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : null,
      practicePlans: (json['practice_plans'] is List)
          ? (json['practice_plans'] as List)
                .map(
                  (e) => PracticePlanItem.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList()
          : null,
      contactDate:
          json['contact_date']?.toString() ??
          (json['contact_details'] is Map
              ? (json['contact_details'] as Map)['contact_date']?.toString()
              : null),
      latitude: json['latitude']?.toString(),
      longitude: json['longitude']?.toString(),
      stripeAccountId: json['stripe_account_id']?.toString(),
      isAccountOnboarding: _nullableIntFromJson(json['is_account_onboarding']),
      genderPreference: json['gender_preference']?.toString(),
      languageSpoken: json['language_spoken']?.toString(),
      distance: (json['distance_range'] ?? json['distance'])?.toString(),
      distanceUnit: json['distance_unit']?.toString(),
      hourlySessionRate: json['hourly_session_rate']?.toString(),
      currency: json['currency']?.toString(),
    );
  }

  // Helper functions for manual parsing (copied from SignInUser logic)
  static int _intFromJson(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    if (value is num) return value.toInt();
    return 0;
  }

  static int? _currentStepFromJson(dynamic value) {
    if (value is String && value.trim().toLowerCase() == 'end') return 999;
    return _nullableIntFromJson(value);
  }

  static int? _nullableIntFromJson(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    if (value is num) return value.toInt();
    return null;
  }

  Map<String, dynamic> toJson() => _$UserProfileToJson(this);
}

@JsonSerializable()
class UpdateProfileRequest {
  final String firstname;
  final String lastname;
  final String role;

  @JsonKey(name: 'address_line_1')
  final String? addressLine1;
  @JsonKey(name: 'address_line_2')
  final String? addressLine2;
  @JsonKey(name: 'address_line_3')
  final String? addressLine3;

  final String? city;
  final String? state;
  @JsonKey(name: 'zip_code')
  final String? zipCode;
  final String? country;

  @JsonKey(name: 'company_name')
  final String? companyName;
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
  final String? faxCodeExt;
  @JsonKey(name: 'fax_number')
  final String? faxNumber;

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'sports_names')
  final List<String>? sportsNames;

  @JsonKey(name: 'invoice_type')
  final int? invoiceType;

  @JsonKey(name: 'is_allowed_family_members')
  final int? isAllowedFamilyMembers;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  @JsonKey(name: 'employer_name')
  final String? employerName;

  @JsonKey(name: 'hr_firstname')
  final String? hrFirstname;

  @JsonKey(name: 'hr_lastname')
  final String? hrLastname;

  @JsonKey(name: 'hr_emailid')
  final String? hrEmailid;

  @JsonKey(name: 'default_date_format')
  final String? defaultDateFormat;

  /// Allows passing role-specific fields without regenerating json models.
  @JsonKey(includeFromJson: false, includeToJson: false)
  final Map<String, dynamic>? extraPayload;

  UpdateProfileRequest({
    required this.firstname,
    required this.lastname,
    required this.role,
    this.addressLine1,
    this.addressLine2,
    this.addressLine3,
    this.city,
    this.state,
    this.zipCode,
    this.country,
    this.companyName,
    this.employerName,
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.faxCodeExt,
    this.faxNumber,
    this.companyWebsite,
    this.sportsNames,
    this.invoiceType,
    this.isAllowedFamilyMembers,
    this.timeZone,
    this.hrFirstname,
    this.hrLastname,
    this.hrEmailid,
    this.defaultDateFormat,
    this.extraPayload,
  });

  factory UpdateProfileRequest.fromJson(Map<String, dynamic> json) =>
      _$UpdateProfileRequestFromJson(json);

  Map<String, dynamic> toJson() {
    final map = _$UpdateProfileRequestToJson(this);
    if (defaultDateFormat != null && defaultDateFormat!.isNotEmpty) {
      map['default_date_format'] = defaultDateFormat;
    }
    if (extraPayload != null) {
      map.addAll(extraPayload!);
    }
    return map;
  }
}

// Club Registration Models
@JsonSerializable()
class ClubSignupStep1Request {
  @JsonKey(name: 'user_id')
  final int userId;

  @JsonKey(name: 'user_role')
  final String userRole;

  @JsonKey(name: 'club_name')
  final String clubName;

  @JsonKey(name: 'no_of_users')
  final int noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int isAddressIsSameAsUser;

  @JsonKey(name: 'address_line1')
  final String addressLine1;

  @JsonKey(name: 'address_line2')
  final String addressLine2;

  final String city;
  final String state;
  final String zipcode;
  final String country;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int isContactDetailsIsSameUser;

  @JsonKey(name: 'office_phone_ext')
  final String officePhoneExt;

  @JsonKey(name: 'office_phone')
  final String officePhone;

  @JsonKey(name: 'mobile_phone_ext')
  final String mobilePhoneExt;

  @JsonKey(name: 'mobile_phone')
  final String mobilePhone;

  @JsonKey(name: 'company_website')
  final String companyWebsite;

  @JsonKey(name: 'sports_is_same_as_user')
  final int sportsIsSameAsUser;

  @JsonKey(name: 'sports_names')
  final List<String> sportsNames;

  @JsonKey(name: 'operational_details')
  final List<OperationalDetail> operationalDetails;

  ClubSignupStep1Request({
    required this.userId,
    required this.userRole,
    required this.clubName,
    required this.noOfUsers,
    required this.isAddressIsSameAsUser,
    required this.addressLine1,
    required this.addressLine2,
    required this.city,
    required this.state,
    required this.zipcode,
    required this.country,
    required this.isContactDetailsIsSameUser,
    required this.officePhoneExt,
    required this.officePhone,
    required this.mobilePhoneExt,
    required this.mobilePhone,
    required this.companyWebsite,
    required this.sportsIsSameAsUser,
    required this.sportsNames,
    required this.operationalDetails,
  });

  factory ClubSignupStep1Request.fromJson(Map<String, dynamic> json) =>
      _$ClubSignupStep1RequestFromJson(json);

  Map<String, dynamic> toJson() => _$ClubSignupStep1RequestToJson(this);
}

@JsonSerializable()
class ClubSignupStep2Request {
  @JsonKey(name: 'user_id')
  final int userId;

  @JsonKey(name: 'club_id')
  final int clubId;

  final List<ClubBranch> branches;

  ClubSignupStep2Request({
    required this.userId,
    required this.clubId,
    required this.branches,
  });

  factory ClubSignupStep2Request.fromJson(Map<String, dynamic> json) =>
      _$ClubSignupStep2RequestFromJson(json);

  Map<String, dynamic> toJson() => _$ClubSignupStep2RequestToJson(this);
}

@JsonSerializable()
class ClubBranch {
  @JsonKey(name: 'club_name')
  final String clubName;

  @JsonKey(name: 'number_of_users')
  final int numberOfUsers;

  @JsonKey(name: 'is_address_same_as_user')
  final int isAddressSameAsUser;

  @JsonKey(name: 'address_line_1')
  final String? addressLine1;

  @JsonKey(name: 'address_line_2')
  final String? addressLine2;

  final String? city;
  final String? state;

  @JsonKey(name: 'zip_code')
  final String? zipCode;

  final String? country;

  @JsonKey(name: 'is_contact_same_as_user')
  final int isContactSameAsUser;

  @JsonKey(name: 'office_phone_ext')
  final String? officePhoneExt;

  @JsonKey(name: 'office_phone')
  final String? officePhone;

  @JsonKey(name: 'mobile_phone_ext')
  final String? mobilePhoneExt;

  @JsonKey(name: 'mobile_phone')
  final String? mobilePhone;

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'operational_details')
  final List<OperationalDetail> operationalDetails;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  @JsonKey(name: 'sports_names')
  final List<String> sportsNames;

  ClubBranch({
    required this.clubName,
    required this.numberOfUsers,
    required this.isAddressSameAsUser,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.zipCode,
    this.country,
    this.timeZone,
    required this.isContactSameAsUser,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    required this.operationalDetails,
    required this.sportsNames,
  });

  factory ClubBranch.fromJson(Map<String, dynamic> json) =>
      _$ClubBranchFromJson(json);

  Map<String, dynamic> toJson() => _$ClubBranchToJson(this);
}

@JsonSerializable()
class OperationalDetail {
  @JsonKey(name: 'open_days')
  final String openDays;

  @JsonKey(name: 'club_start_time')
  final String clubStartTime;

  @JsonKey(name: 'club_end_time')
  final String clubEndTime;

  OperationalDetail({
    required this.openDays,
    required this.clubStartTime,
    required this.clubEndTime,
  });

  factory OperationalDetail.fromJson(Map<String, dynamic> json) =>
      _$OperationalDetailFromJson(json);

  Map<String, dynamic> toJson() => _$OperationalDetailToJson(this);
}

@JsonSerializable()
class ClubSignupResponse {
  @JsonKey(name: 'club_id')
  final int clubId;

  final String message;
  final bool success;

  ClubSignupResponse({
    required this.clubId,
    required this.message,
    required this.success,
  });

  factory ClubSignupResponse.fromJson(Map<String, dynamic> json) =>
      _$ClubSignupResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ClubSignupResponseToJson(this);
}

// Corporate Registration Models
@JsonSerializable()
class CorporateSignupRequest {
  @JsonKey(name: 'user_id')
  final int userId;

  @JsonKey(name: 'user_role')
  final String userRole;

  @JsonKey(name: 'invoice_type')
  final int invoiceType;

  @JsonKey(name: 'is_allowed_family_members')
  final int isAllowedFamilyMembers;

  @JsonKey(name: 'is_company_address_same_as_signup_address')
  final int isCompanyAddressSameAsSignupAddress;

  @JsonKey(name: 'is_contact_details_same_as_signup_contact_details')
  final int isContactDetailsSameAsSignupContactDetails;

  @JsonKey(name: 'company_address')
  final CorporateAddress? companyAddress;

  @JsonKey(name: 'contact_details')
  final CorporateContactDetails? contactDetails;

  @JsonKey(name: 'employer_name')
  final String? employerName;

  @JsonKey(name: 'hr_firstname')
  final String? hrFirstname;

  @JsonKey(name: 'hr_lastname')
  final String? hrLastname;

  @JsonKey(name: 'hr_emailid')
  final String? hrEmailid;

  CorporateSignupRequest({
    required this.userId,
    required this.userRole,
    required this.invoiceType,
    required this.isAllowedFamilyMembers,
    required this.isCompanyAddressSameAsSignupAddress,
    required this.isContactDetailsSameAsSignupContactDetails,
    this.companyAddress,
    this.contactDetails,
    this.employerName,
    this.hrFirstname,
    this.hrLastname,
    this.hrEmailid,
  });

  factory CorporateSignupRequest.fromJson(Map<String, dynamic> json) =>
      _$CorporateSignupRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CorporateSignupRequestToJson(this);
}

/// Time zone option from GET /api/time-zone
class DistanceUnit {
  final int id;
  final String name;
  final String code;

  DistanceUnit({required this.id, required this.name, required this.code});

  factory DistanceUnit.fromJson(Map<String, dynamic> json) => DistanceUnit(
    id: (json['id'] as num?)?.toInt() ?? 0,
    name: (json['name'] ?? '') as String,
    code: (json['code'] ?? '') as String,
  );
}

class TimeZoneItem {
  final int id;
  final String timeZone;
  final String displayName;
  final String currentUtcOffset;

  TimeZoneItem({
    required this.id,
    required this.timeZone,
    required this.displayName,
    required this.currentUtcOffset,
  });

  factory TimeZoneItem.fromJson(Map<String, dynamic> json) => TimeZoneItem(
    id: (json['id'] as num).toInt(),
    timeZone: (json['time_zone'] ?? '') as String,
    displayName: (json['display_name'] ?? '') as String,
    currentUtcOffset: (json['current_utc_offset'] ?? '') as String,
  );
}

@JsonSerializable()
class CorporateAddress {
  @JsonKey(name: 'address_line_1')
  final String address1;

  @JsonKey(name: 'address_line_2')
  final String? address2;

  @JsonKey(name: 'address_line_3')
  final String? address3;

  final String city;
  final String state;

  @JsonKey(name: 'zip_code')
  final String zipCode;

  final String country;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  CorporateAddress({
    required this.address1,
    this.address2,
    this.address3,
    required this.city,
    required this.state,
    required this.zipCode,
    required this.country,
    this.timeZone,
  });

  factory CorporateAddress.fromJson(Map<String, dynamic> json) =>
      _$CorporateAddressFromJson(json);

  Map<String, dynamic> toJson() => _$CorporateAddressToJson(this);
}

@JsonSerializable()
class CorporateContactDetails {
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

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'contact_date')
  final String? contactDate;

  CorporateContactDetails({
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    this.contactDate,
  });

  factory CorporateContactDetails.fromJson(Map<String, dynamic> json) =>
      _$CorporateContactDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$CorporateContactDetailsToJson(this);
}

@JsonSerializable()
class CorporateSignupResponse {
  final int id;

  @JsonKey(name: 'user_id')
  final int userId;

  @JsonKey(name: 'invoice_type')
  final int invoiceType;

  @JsonKey(name: 'is_allowed_family_members')
  final int isAllowedFamilyMembers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int isAddressIsSameAsUser;

  @JsonKey(name: 'address_id')
  final int? addressId;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int isContactDetailsIsSameUser;

  @JsonKey(name: 'contact_details_id')
  final int? contactDetailsId;

  @JsonKey(name: 'is_deleted')
  final int isDeleted;

  @JsonKey(name: 'created_at')
  final String createdAt;

  @JsonKey(name: 'updated_at')
  final String updatedAt;

  CorporateSignupResponse({
    required this.id,
    required this.userId,
    required this.invoiceType,
    required this.isAllowedFamilyMembers,
    required this.isAddressIsSameAsUser,
    this.addressId,
    required this.isContactDetailsIsSameUser,
    this.contactDetailsId,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CorporateSignupResponse.fromJson(Map<String, dynamic> json) =>
      _$CorporateSignupResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CorporateSignupResponseToJson(this);
}

// Coach Registration Models
@JsonSerializable()
class CoachSignupRequest {
  @JsonKey(name: 'no_of_users')
  final int noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int isAddressIsSameAsUser;

  @JsonKey(name: 'address_line1')
  final String? addressLine1;

  @JsonKey(name: 'address_line2')
  final String? addressLine2;

  final String? city;
  final String? state;
  final String? zipcode;
  final String? country;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int isContactDetailsIsSameUser;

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

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  /// Additional role-specific fields that are not yet in generated JSON model.
  /// This allows us to forward API-supported keys without waiting for regen.
  @JsonKey(includeFromJson: false, includeToJson: false)
  final Map<String, dynamic>? extraPayload;

  final List<CoachClub> clubs;

  CoachSignupRequest({
    required this.noOfUsers,
    required this.isAddressIsSameAsUser,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.zipcode,
    this.country,
    required this.isContactDetailsIsSameUser,
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    this.timeZone,
    this.extraPayload,
    required this.clubs,
  });

  factory CoachSignupRequest.fromJson(Map<String, dynamic> json) =>
      _$CoachSignupRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CoachSignupRequestToJson(this);
}

@JsonSerializable()
class CoachClub {
  @JsonKey(name: 'club_id')
  final String clubId;

  @JsonKey(name: 'sport_type')
  final String sportType;

  @JsonKey(name: 'service_days')
  final List<CoachServiceDay> serviceDays;

  CoachClub({
    required this.clubId,
    required this.sportType,
    required this.serviceDays,
  });

  factory CoachClub.fromJson(Map<String, dynamic> json) =>
      _$CoachClubFromJson(json);

  Map<String, dynamic> toJson() => _$CoachClubToJson(this);
}

@JsonSerializable()
class CoachServiceDay {
  final String day;

  @JsonKey(name: 'time_slots_start')
  final String timeSlotsStart;

  @JsonKey(name: 'time_slots_end')
  final String timeSlotsEnd;

  CoachServiceDay({
    required this.day,
    required this.timeSlotsStart,
    required this.timeSlotsEnd,
  });

  factory CoachServiceDay.fromJson(Map<String, dynamic> json) =>
      _$CoachServiceDayFromJson(json);

  Map<String, dynamic> toJson() => _$CoachServiceDayToJson(this);
}

// Freelancer Registration Models
@JsonSerializable()
class FreelancerSignupRequest {
  @JsonKey(name: 'user_role')
  final String userRole;

  @JsonKey(name: 'no_of_users')
  final int noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int isAddressIsSameAsUser;

  @JsonKey(name: 'address_line1')
  final String? addressLine1;

  @JsonKey(name: 'address_line2')
  final String? addressLine2;

  @JsonKey(name: 'address_line3')
  final String? addressLine3;

  final String? city;
  final String? state;
  final String? zipcode;
  final String? country;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int isContactDetailsIsSameUser;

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

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  @JsonKey(name: 'contact_date')
  final String? contactDate;

  FreelancerSignupRequest({
    required this.userRole,
    required this.noOfUsers,
    required this.isAddressIsSameAsUser,
    this.addressLine1,
    this.addressLine2,
    this.addressLine3,
    this.city,
    this.state,
    this.zipcode,
    this.country,
    required this.isContactDetailsIsSameUser,
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    this.timeZone,
    this.contactDate,
  });

  factory FreelancerSignupRequest.fromJson(Map<String, dynamic> json) =>
      _$FreelancerSignupRequestFromJson(json);

  Map<String, dynamic> toJson() => _$FreelancerSignupRequestToJson(this);
}

@JsonSerializable()
class FreelancerSignupResponse {
  final bool success;
  final String message;

  @JsonKey(name: 'freelancer_id')
  final int freelancerId;

  FreelancerSignupResponse({
    required this.success,
    required this.message,
    required this.freelancerId,
  });

  factory FreelancerSignupResponse.fromJson(Map<String, dynamic> json) =>
      _$FreelancerSignupResponseFromJson(json);

  Map<String, dynamic> toJson() => _$FreelancerSignupResponseToJson(this);
}

// OTP Models
@JsonSerializable()
class SendOtpRequest {
  final String email;

  SendOtpRequest({required this.email});

  factory SendOtpRequest.fromJson(Map<String, dynamic> json) =>
      _$SendOtpRequestFromJson(json);

  Map<String, dynamic> toJson() => _$SendOtpRequestToJson(this);
}

@JsonSerializable()
class SendOtpResponse {
  final bool success;
  final String message;
  @JsonKey(name: 'lineNumber')
  final int? lineNumber;

  SendOtpResponse({
    required this.success,
    required this.message,
    this.lineNumber,
  });

  factory SendOtpResponse.fromJson(Map<String, dynamic> json) =>
      _$SendOtpResponseFromJson(json);

  Map<String, dynamic> toJson() => _$SendOtpResponseToJson(this);
}

@JsonSerializable()
class VerifyOtpRequest {
  final String email;
  final String otp;

  VerifyOtpRequest({required this.email, required this.otp});

  factory VerifyOtpRequest.fromJson(Map<String, dynamic> json) =>
      _$VerifyOtpRequestFromJson(json);

  Map<String, dynamic> toJson() => _$VerifyOtpRequestToJson(this);
}

@JsonSerializable()
class VerifyOtpResponse {
  final String message;
  final bool verified;

  VerifyOtpResponse({required this.message, required this.verified});

  factory VerifyOtpResponse.fromJson(Map<String, dynamic> json) =>
      _$VerifyOtpResponseFromJson(json);

  Map<String, dynamic> toJson() => _$VerifyOtpResponseToJson(this);
}

@JsonSerializable()
class CheckEmailVerificationRequest {
  final String email;

  CheckEmailVerificationRequest({required this.email});

  factory CheckEmailVerificationRequest.fromJson(Map<String, dynamic> json) =>
      _$CheckEmailVerificationRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CheckEmailVerificationRequestToJson(this);
}

@JsonSerializable()
class CheckEmailVerificationResponse {
  final bool verified;
  final String message;

  CheckEmailVerificationResponse({
    required this.verified,
    required this.message,
  });

  factory CheckEmailVerificationResponse.fromJson(Map<String, dynamic> json) =>
      _$CheckEmailVerificationResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CheckEmailVerificationResponseToJson(this);
}

// Forgot Password Models
@JsonSerializable()
class ForgotPasswordRequest {
  final String email;

  ForgotPasswordRequest({required this.email});

  factory ForgotPasswordRequest.fromJson(Map<String, dynamic> json) =>
      _$ForgotPasswordRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ForgotPasswordRequestToJson(this);
}

@JsonSerializable()
class ForgotPasswordResponse {
  final String message;
  final bool success;
  final String? token;

  ForgotPasswordResponse({
    required this.message,
    required this.success,
    this.token,
  });

  factory ForgotPasswordResponse.fromJson(Map<String, dynamic> json) =>
      _$ForgotPasswordResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ForgotPasswordResponseToJson(this);
}

// Merchandizer Registration Models
@JsonSerializable(includeIfNull: false)
class MerchandizerSignupRequest {
  @JsonKey(name: 'user_role')
  final String userRole;

  @JsonKey(name: 'branch_name')
  final String branchName;

  @JsonKey(name: 'no_of_users')
  final int noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int isAddressIsSameAsUser;

  @JsonKey(name: 'address_line1')
  final String? addressLine1;

  @JsonKey(name: 'address_line2')
  final String? addressLine2;

  final String? city;
  final String? state;
  final String? zipcode;
  final String? country;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int isContactDetailsIsSameUser;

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

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  MerchandizerSignupRequest({
    required this.userRole,
    required this.branchName,
    required this.noOfUsers,
    required this.isAddressIsSameAsUser,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.zipcode,
    this.country,
    required this.isContactDetailsIsSameUser,
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    this.timeZone,
  });

  factory MerchandizerSignupRequest.fromJson(Map<String, dynamic> json) =>
      _$MerchandizerSignupRequestFromJson(json);

  Map<String, dynamic> toJson() => _$MerchandizerSignupRequestToJson(this);
}

@JsonSerializable()
class MerchandizerSignupResponse {
  final bool success;
  final String message;

  @JsonKey(name: 'merchandizer_id')
  final int merchandizerId;

  MerchandizerSignupResponse({
    required this.success,
    required this.message,
    required this.merchandizerId,
  });

  factory MerchandizerSignupResponse.fromJson(Map<String, dynamic> json) =>
      _$MerchandizerSignupResponseFromJson(json);

  Map<String, dynamic> toJson() => _$MerchandizerSignupResponseToJson(this);
}

@JsonSerializable()
class MerchandizerBranch {
  @JsonKey(name: 'branch_name')
  final String branchName;

  @JsonKey(name: 'no_of_users')
  final int noOfUsers;

  @JsonKey(name: 'is_address_same_as_user')
  final int isAddressSameAsUser;

  @JsonKey(name: 'address_line_1')
  final String? addressLine1;

  @JsonKey(name: 'address_line_2')
  final String? addressLine2;

  final String? city;
  final String? state;

  @JsonKey(name: 'zip_code')
  final String? zipCode;

  final String? country;

  @JsonKey(name: 'is_contact_same_as_user')
  final int isContactSameAsUser;

  @JsonKey(name: 'office_phone_ext')
  final String? officePhoneExt;

  @JsonKey(name: 'office_phone')
  final String? officePhone;

  @JsonKey(name: 'mobile_phone_ext')
  final String? mobilePhoneExt;

  @JsonKey(name: 'mobile_phone')
  final String? mobilePhone;

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  @JsonKey(name: 'sports_names')
  final List<String> sportsNames;

  @JsonKey(name: 'contact_date')
  final String? contactDate;

  MerchandizerBranch({
    required this.branchName,
    required this.noOfUsers,
    required this.isAddressSameAsUser,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.zipCode,
    this.country,
    required this.isContactSameAsUser,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    this.timeZone,
    required this.sportsNames,
    this.contactDate,
  });

  factory MerchandizerBranch.fromJson(Map<String, dynamic> json) =>
      _$MerchandizerBranchFromJson(json);

  Map<String, dynamic> toJson() => _$MerchandizerBranchToJson(this);
}

@JsonSerializable()
class MerchandizerBranchSignupRequest {
  final List<MerchandizerBranch> branches;

  MerchandizerBranchSignupRequest({required this.branches});

  factory MerchandizerBranchSignupRequest.fromJson(Map<String, dynamic> json) =>
      _$MerchandizerBranchSignupRequestFromJson(json);

  Map<String, dynamic> toJson() =>
      _$MerchandizerBranchSignupRequestToJson(this);
}

@JsonSerializable()
class MerchandizerBranchData {
  final int id;
  @JsonKey(name: 'user_id')
  final int userId;
  @JsonKey(name: 'parent_id')
  final int parentId;
  @JsonKey(name: 'branch_name')
  final String branchName;
  @JsonKey(name: 'no_of_branches')
  final int? noOfBranches;
  @JsonKey(name: 'no_of_users')
  final int noOfUsers;
  @JsonKey(name: 'is_address_is_same_as_user')
  final int isAddressIsSameAsUser;
  @JsonKey(name: 'address_id')
  final int? addressId;
  @JsonKey(name: 'is_contact_details_is_same_user')
  final int isContactDetailsIsSameUser;
  @JsonKey(name: 'sports_names')
  final String sportsNames;
  @JsonKey(name: 'contact_details_id')
  final int? contactDetailsId;
  @JsonKey(name: 'is_deleted')
  final int isDeleted;
  @JsonKey(name: 'created_at')
  final String createdAt;
  @JsonKey(name: 'updated_at')
  final String updatedAt;

  MerchandizerBranchData({
    required this.id,
    required this.userId,
    required this.parentId,
    required this.branchName,
    this.noOfBranches,
    required this.noOfUsers,
    required this.isAddressIsSameAsUser,
    this.addressId,
    required this.isContactDetailsIsSameUser,
    required this.sportsNames,
    this.contactDetailsId,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MerchandizerBranchData.fromJson(Map<String, dynamic> json) =>
      _$MerchandizerBranchDataFromJson(json);

  Map<String, dynamic> toJson() => _$MerchandizerBranchDataToJson(this);
}

@JsonSerializable()
class MerchandizerBranchSignupResponse {
  final bool success;
  final String message;
  final List<MerchandizerBranchData> data;

  MerchandizerBranchSignupResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory MerchandizerBranchSignupResponse.fromJson(
    Map<String, dynamic> json,
  ) => _$MerchandizerBranchSignupResponseFromJson(json);

  Map<String, dynamic> toJson() =>
      _$MerchandizerBranchSignupResponseToJson(this);
}

// Paid Services Models
@JsonSerializable()
class PaidService {
  final int id;
  @JsonKey(name: 'user_role')
  final String userRole;
  @JsonKey(name: 'icon_name')
  final String iconName;
  final String name;
  @JsonKey(name: 'name_slug')
  final String? nameSlug;
  @JsonKey(name: 'sequence_no')
  final int? sequenceNo;
  @JsonKey(name: 'service_type')
  final String? serviceType;
  @JsonKey(name: 'description_1')
  final String? description1;
  @JsonKey(name: 'description_2')
  final String? description2;
  @JsonKey(name: 'stripe_product_id')
  final String? stripeProductId;
  @JsonKey(name: 'stripe_price_id')
  final String? stripePriceId;
  @JsonKey(name: 'paypal_product_id')
  final String? paypalProductId;
  final String? duration;
  final String amount;
  @JsonKey(name: 'is_active')
  final int isActive;
  @JsonKey(name: 'is_deleted')
  final int isDeleted;
  @JsonKey(name: 'created_at')
  final String createdAt;
  @JsonKey(name: 'updated_at')
  final String updatedAt;

  @JsonKey(name: 'image_url')
  final String? imageUrl;

  String? get slug => nameSlug;

  PaidService({
    required this.id,
    required this.userRole,
    required this.iconName,
    required this.name,
    this.nameSlug,
    this.sequenceNo,
    this.serviceType,
    this.description1,
    this.description2,
    this.stripeProductId,
    this.stripePriceId,
    this.paypalProductId,
    this.duration,
    required this.amount,
    required this.isActive,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
    this.imageUrl,
  });

  factory PaidService.fromJson(Map<String, dynamic> json) => PaidService(
    id: (json['id'] as num).toInt(),
    userRole: (json['user_role'] ?? '') as String,
    iconName: (json['icon_name'] ?? '') as String,
    name: (json['name'] ?? '') as String,
    nameSlug: json['name_slug'] as String?,
    sequenceNo: (json['sequence_no'] as num?)?.toInt(),
    serviceType: json['service_type'] as String?,
    description1: json['description_1'] as String?,
    description2: json['description_2'] as String?,
    stripeProductId: json['stripe_product_id'] as String?,
    stripePriceId: json['stripe_price_id'] as String?,
    paypalProductId: json['paypal_product_id'] as String?,
    duration: json['duration'] as String?,
    amount: (json['amount'] ?? '0') as String,
    isActive: (json['is_active'] as num?)?.toInt() ?? 0,
    isDeleted: (json['is_deleted'] as num?)?.toInt() ?? 0,
    createdAt: (json['created_at'] ?? '') as String,
    updatedAt: (json['updated_at'] ?? '') as String,
    imageUrl: json['image_url'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_role': userRole,
    'icon_name': iconName,
    'name': name,
    'name_slug': nameSlug,
    'sequence_no': sequenceNo,
    'service_type': serviceType,
    'description_1': description1,
    'description_2': description2,
    'stripe_product_id': stripeProductId,
    'stripe_price_id': stripePriceId,
    'paypal_product_id': paypalProductId,
    'duration': duration,
    'amount': amount,
    'is_active': isActive,
    'is_deleted': isDeleted,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'image_url': imageUrl,
  };

  /// Get amount as double
  double get amountValue => double.tryParse(amount) ?? 0.0;

  /// Check if service is active
  bool get isServiceActive => isActive == 1;
}

@JsonSerializable()
class PaidServicesResponse {
  final bool success;
  final String message;
  final List<PaidService> data;

  PaidServicesResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory PaidServicesResponse.fromJson(Map<String, dynamic> json) =>
      _$PaidServicesResponseFromJson(json);

  Map<String, dynamic> toJson() => _$PaidServicesResponseToJson(this);
}

// Save Optional Paid Services Request Model
@JsonSerializable()
class SaveOptionalPaidServicesRequest {
  @JsonKey(name: 'user_role')
  final String userRole;

  @JsonKey(name: 'optional_services_ids')
  final List<int> optionalServicesIds;

  @JsonKey(name: 'club_users_count', includeIfNull: false)
  final int? clubUsersCount;

  @JsonKey(name: 'merchandizer_user_count', includeIfNull: false)
  final int? merchandizerUserCount;

  @JsonKey(name: 'merchandizer_club_ids', includeIfNull: false)
  final List<int>? merchandizerClubIds;

  @JsonKey(name: 'coach_users_count', includeIfNull: false)
  final int? coachUsersCount;

  @JsonKey(name: 'freelancer_users_count', includeIfNull: false)
  final int? freelancerUsersCount;

  @JsonKey(name: 'freelancer_club_ids', includeIfNull: false)
  final List<int>? freelancerClubIds;

  @JsonKey(name: 'member_club_ids', includeIfNull: false)
  final List<int>? memberClubIds;

  @JsonKey(name: 'freelancer_priority_booking_club_ids', includeIfNull: false)
  final List<int>? freelancerPriorityBookingClubIds;

  @JsonKey(name: 'merchandizer_priority_booking_club_ids', includeIfNull: false)
  final List<int>? merchandizerPriorityBookingClubIds;

  @JsonKey(name: 'member_priority_booking_club_ids', includeIfNull: false)
  final List<int>? memberPriorityBookingClubIds;

  @JsonKey(name: 'coach_priority_booking_club_ids', includeIfNull: false)
  final List<int>? coachPriorityBookingClubIds;

  @JsonKey(name: 'club_priority_booking_club_ids', includeIfNull: false)
  final List<int>? clubPriorityBookingClubIds;

  @JsonKey(name: 'merchandizer_access_clubs_count', includeIfNull: false)
  final int? merchandizerAccessClubsCount;

  @JsonKey(name: 'coach_access_clubs_count', includeIfNull: false)
  final int? coachAccessClubsCount;

  @JsonKey(name: 'freelancer_access_clubs_count', includeIfNull: false)
  final int? freelancerAccessClubsCount;

  @JsonKey(name: 'coach_club_ids', includeIfNull: false)
  final List<int>? coachClubIds;

  @JsonKey(name: 'corporate_priority_booking_club_ids', includeIfNull: false)
  final List<int>? corporatePriorityBookingClubIds;

  @JsonKey(name: 'branches_count_for_club_branches', includeIfNull: false)
  final int? branchesCountForClubBranches;

  @JsonKey(
    name: 'branches_count_for_merchandizer_branches',
    includeIfNull: false,
  )
  final int? branchesCountForMerchandizerBranches;

  @JsonKey(name: 'member_priority_booking_count', includeIfNull: false)
  final int? memberPriorityBookingCount;

  SaveOptionalPaidServicesRequest({
    required this.userRole,
    required this.optionalServicesIds,
    this.clubUsersCount,
    this.merchandizerUserCount,
    this.merchandizerClubIds,
    this.coachUsersCount,
    this.freelancerUsersCount,
    this.freelancerClubIds,
    this.memberClubIds,
    this.freelancerPriorityBookingClubIds,
    this.merchandizerPriorityBookingClubIds,
    this.memberPriorityBookingClubIds,
    this.coachPriorityBookingClubIds,
    this.clubPriorityBookingClubIds,
    this.merchandizerAccessClubsCount,
    this.coachAccessClubsCount,
    this.freelancerAccessClubsCount,
    this.coachClubIds,
    this.corporatePriorityBookingClubIds,
    this.branchesCountForClubBranches,
    this.branchesCountForMerchandizerBranches,
    this.memberPriorityBookingCount,
  });

  Map<String, dynamic> toJson() {
    final val = <String, dynamic>{'optional_services_ids': optionalServicesIds};

    void writeNotNull(String key, dynamic value) {
      if (value != null) {
        val[key] = value;
      }
    }

    if (userRole.isNotEmpty) {
      writeNotNull('user_role', userRole);
    }
    writeNotNull('club_users_count', clubUsersCount);
    writeNotNull('merchandizer_user_count', merchandizerUserCount);
    writeNotNull('merchandizer_club_ids', merchandizerClubIds);
    writeNotNull('coach_users_count', coachUsersCount);
    writeNotNull('freelancer_users_count', freelancerUsersCount);
    writeNotNull('freelancer_club_ids', freelancerClubIds);
    writeNotNull('member_club_ids', memberClubIds);
    writeNotNull(
      'freelancer_priority_booking_club_ids',
      freelancerPriorityBookingClubIds,
    );
    writeNotNull(
      'merchandizer_priority_booking_club_ids',
      merchandizerPriorityBookingClubIds,
    );
    writeNotNull(
      'member_priority_booking_club_ids',
      memberPriorityBookingClubIds,
    );
    writeNotNull(
      'coach_priority_booking_club_ids',
      coachPriorityBookingClubIds,
    );
    writeNotNull('club_priority_booking_club_ids', clubPriorityBookingClubIds);
    writeNotNull(
      'merchandizer_access_clubs_count',
      merchandizerAccessClubsCount,
    );
    writeNotNull('coach_access_clubs_count', coachAccessClubsCount);
    writeNotNull('freelancer_access_clubs_count', freelancerAccessClubsCount);
    writeNotNull('coach_club_ids', coachClubIds);
    writeNotNull(
      'corporate_priority_booking_club_ids',
      corporatePriorityBookingClubIds,
    );
    writeNotNull(
      'branches_count_for_club_branches',
      branchesCountForClubBranches,
    );
    writeNotNull(
      'branches_count_for_merchandizer_branches',
      branchesCountForMerchandizerBranches,
    );
    writeNotNull('member_priority_booking_count', memberPriorityBookingCount);

    return val;
  }

  factory SaveOptionalPaidServicesRequest.fromJson(Map<String, dynamic> json) {
    final clubJson = json['club'] as Map?;
    final merchandizerJson = json['merchandizer'] as Map?;
    final coachJson = json['coach'] as Map?;
    final freelancerJson = json['freelancer'] as Map?;
    final corporateJson = json['corporate'] as Map?;
    final branchesJson = json['branches'] as Map?;
    final memberJson = json['member'] as Map?;

    List<int>? parseList(dynamic direct, dynamic nested) {
      final source = direct ?? nested;
      if (source is List) return source.map((e) => e as int).toList();
      return null;
    }

    return SaveOptionalPaidServicesRequest(
      userRole: (json['user_role'] ?? '') as String,
      optionalServicesIds:
          (json['optional_services_ids'] as List?)
              ?.map((e) => e as int)
              .toList() ??
          [],
      clubUsersCount:
          (json['club_users_count'] ?? clubJson?['club_users_count']) as int?,
      clubPriorityBookingClubIds: parseList(
        json['club_priority_booking_club_ids'],
        clubJson?['club_priority_booking_club_ids'],
      ),
      merchandizerClubIds: parseList(
        json['merchandizer_club_ids'],
        merchandizerJson?['merchandizer_club_ids'],
      ),
      merchandizerUserCount:
          (json['merchandizer_user_count'] ??
                  merchandizerJson?['merchandizer_user_count'])
              as int?,
      merchandizerAccessClubsCount:
          (json['merchandizer_access_clubs_count'] ??
                  merchandizerJson?['merchandizer_access_clubs_count'])
              as int?,
      merchandizerPriorityBookingClubIds: parseList(
        json['merchandizer_priority_booking_club_ids'],
        merchandizerJson?['merchandizer_priority_booking_club_ids'],
      ),
      coachUsersCount:
          (json['coach_users_count'] ?? coachJson?['coach_users_count'])
              as int?,
      coachAccessClubsCount:
          (json['coach_access_clubs_count'] ??
                  coachJson?['coach_access_clubs_count'])
              as int?,
      coachPriorityBookingClubIds: parseList(
        json['coach_priority_booking_club_ids'],
        coachJson?['coach_priority_booking_club_ids'],
      ),
      coachClubIds: parseList(
        json['coach_club_ids'],
        coachJson?['coach_club_ids'],
      ),
      freelancerUsersCount:
          (json['freelancer_users_count'] ??
                  freelancerJson?['freelancer_users_count'])
              as int?,
      freelancerClubIds: parseList(
        json['freelancer_club_ids'],
        freelancerJson?['freelancer_club_ids'],
      ),
      freelancerAccessClubsCount:
          (json['freelancer_access_clubs_count'] ??
                  freelancerJson?['freelancer_access_clubs_count'])
              as int?,
      freelancerPriorityBookingClubIds: parseList(
        json['freelancer_priority_booking_club_ids'],
        freelancerJson?['freelancer_priority_booking_club_ids'],
      ),
      corporatePriorityBookingClubIds: parseList(
        json['corporate_priority_booking_club_ids'],
        corporateJson?['corporate_priority_booking_club_ids'],
      ),
      branchesCountForClubBranches:
          (json['branches_count_for_club_branches'] ??
                  branchesJson?['branches_count_for_club_branches'])
              as int?,
      branchesCountForMerchandizerBranches:
          (json['branches_count_for_merchandizer_branches'] ??
                  branchesJson?['branches_count_for_merchandizer_branches'])
              as int?,
      memberPriorityBookingCount:
          (json['member_priority_booking_count'] ??
                  memberJson?['member_priority_booking_count'])
              as int?,
      memberClubIds: parseList(
        json['member_club_ids'],
        memberJson?['member_club_ids'],
      ),
      memberPriorityBookingClubIds: parseList(
        json['member_priority_booking_club_ids'],
        memberJson?['member_priority_booking_club_ids'],
      ),
    );
  }
}

@JsonSerializable()
class SaveOptionalPaidServicesResponse {
  final bool success;
  final String message;
  final Map<String, dynamic>? data;

  SaveOptionalPaidServicesResponse({
    required this.success,
    required this.message,
    this.data,
  });

  factory SaveOptionalPaidServicesResponse.fromJson(
    Map<String, dynamic> json,
  ) => _$SaveOptionalPaidServicesResponseFromJson(json);

  Map<String, dynamic> toJson() =>
      _$SaveOptionalPaidServicesResponseToJson(this);
}

// Club List Models
@JsonSerializable()
class Club {
  final int id;
  @JsonKey(name: 'club_name')
  final String clubName;
  final List<dynamic>? branches;

  Club({required this.id, required this.clubName, this.branches});

  List<int> get branchIds {
    if (branches == null) return const [];
    final ids = <int>[];
    for (final b in branches!) {
      if (b is Map && b['id'] != null) {
        final id = (b['id'] as num).toInt();
        ids.add(id);
      }
    }
    return ids;
  }

  bool matchesAny(Iterable<int> targetIds) =>
      targetIds.contains(id) || branchIds.any(targetIds.contains);

  factory Club.fromJson(Map<String, dynamic> json) => _$ClubFromJson(json);

  Map<String, dynamic> toJson() => _$ClubToJson(this);
}

@JsonSerializable()
class ClubListResponse {
  final bool success;
  final String message;
  final List<Club> data;

  ClubListResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory ClubListResponse.fromJson(Map<String, dynamic> json) =>
      _$ClubListResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ClubListResponseToJson(this);
}

/// Coach club association (from signup-getAllCoachClubs).
@JsonSerializable()
class CoachClubItem {
  final int id;
  @JsonKey(name: 'user_id')
  final int userId;
  @JsonKey(name: 'club_id')
  final int clubId;
  @JsonKey(name: 'sport_type')
  final String sportType;

  CoachClubItem({
    required this.id,
    required this.userId,
    required this.clubId,
    required this.sportType,
  });

  factory CoachClubItem.fromJson(Map<String, dynamic> json) =>
      _$CoachClubItemFromJson(json);

  Map<String, dynamic> toJson() => _$CoachClubItemToJson(this);
}

// Merchandizer Branch List Models
@JsonSerializable()
class MerchandizerBranchListItem {
  final int id;
  @JsonKey(name: 'merchandizer_branch_name')
  final String merchandizerBranchName;

  MerchandizerBranchListItem({
    required this.id,
    required this.merchandizerBranchName,
  });

  factory MerchandizerBranchListItem.fromJson(Map<String, dynamic> json) =>
      _$MerchandizerBranchListItemFromJson(json);

  Map<String, dynamic> toJson() => _$MerchandizerBranchListItemToJson(this);
}

@JsonSerializable()
class MerchandizerBranchListResponse {
  final bool success;
  final String message;
  final List<MerchandizerBranchListItem> data;

  MerchandizerBranchListResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory MerchandizerBranchListResponse.fromJson(Map<String, dynamic> json) =>
      _$MerchandizerBranchListResponseFromJson(json);

  Map<String, dynamic> toJson() => _$MerchandizerBranchListResponseToJson(this);
}

// ==================== Sports Models ====================
@JsonSerializable()
class Sport {
  final int id;

  @JsonKey(name: 'sports_name')
  final String sportsName;

  @JsonKey(name: 'image_path')
  final String? imagePath;

  @JsonKey(name: 'is_approve')
  final int isApprove;

  @JsonKey(name: 'is_active')
  final int isActive;

  @JsonKey(name: 'is_deleted')
  final int isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'image_url')
  final String? imageUrl;

  Sport({
    required this.id,
    required this.sportsName,
    this.imagePath,
    required this.isApprove,
    required this.isActive,
    required this.isDeleted,
    this.createdAt,
    this.updatedAt,
    this.imageUrl,
  });

  factory Sport.fromJson(Map<String, dynamic> json) => _$SportFromJson(json);

  Map<String, dynamic> toJson() => _$SportToJson(this);
}

@JsonSerializable()
class SportsListData {
  @JsonKey(name: 'current_page')
  final int currentPage;

  final List<Sport> data;

  @JsonKey(name: 'first_page_url')
  final String? firstPageUrl;

  final int from;

  @JsonKey(name: 'last_page')
  final int lastPage;

  @JsonKey(name: 'last_page_url')
  final String? lastPageUrl;

  final List<dynamic> links;

  @JsonKey(name: 'next_page_url')
  final String? nextPageUrl;

  final String path;

  @JsonKey(name: 'per_page')
  final int perPage;

  @JsonKey(name: 'prev_page_url')
  final String? prevPageUrl;

  final int to;

  final int total;

  SportsListData({
    required this.currentPage,
    required this.data,
    this.firstPageUrl,
    required this.from,
    required this.lastPage,
    this.lastPageUrl,
    required this.links,
    this.nextPageUrl,
    required this.path,
    required this.perPage,
    this.prevPageUrl,
    required this.to,
    required this.total,
  });

  factory SportsListData.fromJson(Map<String, dynamic> json) =>
      _$SportsListDataFromJson(json);

  Map<String, dynamic> toJson() => _$SportsListDataToJson(this);
}

@JsonSerializable()
class SportsListResponse {
  final bool success;
  final String message;
  final List<Sport> data;

  SportsListResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory SportsListResponse.fromJson(Map<String, dynamic> json) =>
      _$SportsListResponseFromJson(json);

  Map<String, dynamic> toJson() => _$SportsListResponseToJson(this);
}

// ==================== City Models ====================
@JsonSerializable()
class City {
  final int id;
  final String name;

  @JsonKey(name: 'state_id')
  final int stateId;

  @JsonKey(name: 'city_short_name')
  final String? cityShortName;

  final int status;

  @JsonKey(name: 'created_on')
  final String? createdOn;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  City({
    required this.id,
    required this.name,
    required this.stateId,
    this.cityShortName,
    required this.status,
    this.createdOn,
    this.createdAt,
    this.updatedAt,
  });

  factory City.fromJson(Map<String, dynamic> json) => _$CityFromJson(json);

  Map<String, dynamic> toJson() => _$CityToJson(this);
}

@JsonSerializable()
class CitySearchResponse {
  final bool success;

  @JsonKey(name: 'search_name')
  final String searchName;

  final String message;
  final List<City> data;

  CitySearchResponse({
    required this.success,
    required this.searchName,
    required this.message,
    required this.data,
  });

  factory CitySearchResponse.fromJson(Map<String, dynamic> json) =>
      _$CitySearchResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CitySearchResponseToJson(this);
}

@JsonSerializable()
class CityDetailsData {
  @JsonKey(name: 'city_name')
  final String cityName;

  @JsonKey(name: 'city_short_name')
  final String? cityShortName;

  @JsonKey(name: 'state_id')
  final int stateId;

  final int status;

  @JsonKey(name: 'created_on')
  final String? createdOn;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  @JsonKey(name: 'state_name')
  final String stateName;

  @JsonKey(name: 'state_short_name')
  final String? stateShortName;

  @JsonKey(name: 'country_id')
  final int countryId;

  @JsonKey(name: 'country_name')
  final String countryName;

  @JsonKey(name: 'country_short_name')
  final String? countryShortName;

  @JsonKey(name: 'country_currency')
  final String countryCurrency;

  @JsonKey(name: 'currency_symbol')
  final String currencySymbol;

  CityDetailsData({
    required this.cityName,
    this.cityShortName,
    required this.stateId,
    required this.status,
    this.createdOn,
    this.createdAt,
    this.updatedAt,
    required this.stateName,
    this.stateShortName,
    required this.countryId,
    required this.countryName,
    this.countryShortName,
    required this.countryCurrency,
    required this.currencySymbol,
  });

  factory CityDetailsData.fromJson(Map<String, dynamic> json) =>
      _$CityDetailsDataFromJson(json);

  Map<String, dynamic> toJson() => _$CityDetailsDataToJson(this);
}

@JsonSerializable()
class CityDetailsResponse {
  final bool success;
  final CityDetailsData data;

  CityDetailsResponse({required this.success, required this.data});

  factory CityDetailsResponse.fromJson(Map<String, dynamic> json) =>
      _$CityDetailsResponseFromJson(json);

  Map<String, dynamic> toJson() => _$CityDetailsResponseToJson(this);
}

// ==================== Phone Code Models ====================
@JsonSerializable()
class PhoneCode {
  final int id;

  @JsonKey(name: 'country_name')
  final String countryName;

  @JsonKey(name: 'country_short_name')
  final String? countryShortName;

  final int phonecode;

  PhoneCode({
    required this.id,
    required this.countryName,
    this.countryShortName,
    required this.phonecode,
  });

  factory PhoneCode.fromJson(Map<String, dynamic> json) =>
      _$PhoneCodeFromJson(json);

  Map<String, dynamic> toJson() => _$PhoneCodeToJson(this);
}

@JsonSerializable()
class PhoneCodeResponse {
  final bool success;
  final String message;
  final List<PhoneCode> data;

  PhoneCodeResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory PhoneCodeResponse.fromJson(Map<String, dynamic> json) =>
      _$PhoneCodeResponseFromJson(json);

  Map<String, dynamic> toJson() => _$PhoneCodeResponseToJson(this);
}

// ==================== Coach Experience Level Models ====================
@JsonSerializable()
class MstCoachExperienceLevel {
  final int id;
  final String name;

  @JsonKey(name: 'is_active')
  final int isActive;

  @JsonKey(name: 'is_deleted')
  final int isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  MstCoachExperienceLevel({
    required this.id,
    required this.name,
    required this.isActive,
    required this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory MstCoachExperienceLevel.fromJson(Map<String, dynamic> json) =>
      _$MstCoachExperienceLevelFromJson(json);

  Map<String, dynamic> toJson() => _$MstCoachExperienceLevelToJson(this);
}

@JsonSerializable()
class CoachExperienceLevelListData {
  @JsonKey(name: 'current_page')
  final int currentPage;

  final List<MstCoachExperienceLevel> data;

  @JsonKey(name: 'first_page_url')
  final String? firstPageUrl;

  final int from;

  @JsonKey(name: 'last_page')
  final int lastPage;

  @JsonKey(name: 'last_page_url')
  final String? lastPageUrl;

  final List<dynamic> links;

  @JsonKey(name: 'next_page_url')
  final String? nextPageUrl;

  final String path;

  @JsonKey(name: 'per_page')
  final int perPage;

  @JsonKey(name: 'prev_page_url')
  final String? prevPageUrl;

  final int to;

  final int total;

  CoachExperienceLevelListData({
    required this.currentPage,
    required this.data,
    this.firstPageUrl,
    required this.from,
    required this.lastPage,
    this.lastPageUrl,
    required this.links,
    this.nextPageUrl,
    required this.path,
    required this.perPage,
    this.prevPageUrl,
    required this.to,
    required this.total,
  });

  factory CoachExperienceLevelListData.fromJson(Map<String, dynamic> json) =>
      _$CoachExperienceLevelListDataFromJson(json);

  Map<String, dynamic> toJson() => _$CoachExperienceLevelListDataToJson(this);
}

@JsonSerializable()
class CoachExperienceLevelListResponse {
  final bool success;
  final String message;
  final CoachExperienceLevelListData data;

  CoachExperienceLevelListResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory CoachExperienceLevelListResponse.fromJson(
    Map<String, dynamic> json,
  ) => _$CoachExperienceLevelListResponseFromJson(json);

  Map<String, dynamic> toJson() =>
      _$CoachExperienceLevelListResponseToJson(this);
}

// ==================== Club Days Models ====================
@JsonSerializable()
class MstClubDay {
  final int id;
  final String name;

  @JsonKey(name: 'is_active')
  final int isActive;

  @JsonKey(name: 'is_deleted')
  final int isDeleted;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'updated_at')
  final String? updatedAt;

  MstClubDay({
    required this.id,
    required this.name,
    required this.isActive,
    required this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory MstClubDay.fromJson(Map<String, dynamic> json) =>
      _$MstClubDayFromJson(json);

  Map<String, dynamic> toJson() => _$MstClubDayToJson(this);
}

@JsonSerializable()
class ClubDaysListData {
  @JsonKey(name: 'current_page')
  final int currentPage;

  final List<MstClubDay> data;

  @JsonKey(name: 'first_page_url')
  final String? firstPageUrl;

  final int from;

  @JsonKey(name: 'last_page')
  final int lastPage;

  @JsonKey(name: 'last_page_url')
  final String? lastPageUrl;

  final List<dynamic> links;

  @JsonKey(name: 'next_page_url')
  final String? nextPageUrl;

  final String path;

  @JsonKey(name: 'per_page')
  final int perPage;

  @JsonKey(name: 'prev_page_url')
  final String? prevPageUrl;

  final int to;

  final int total;

  ClubDaysListData({
    required this.currentPage,
    required this.data,
    this.firstPageUrl,
    required this.from,
    required this.lastPage,
    this.lastPageUrl,
    required this.links,
    this.nextPageUrl,
    required this.path,
    required this.perPage,
    this.prevPageUrl,
    required this.to,
    required this.total,
  });

  factory ClubDaysListData.fromJson(Map<String, dynamic> json) =>
      _$ClubDaysListDataFromJson(json);

  Map<String, dynamic> toJson() => _$ClubDaysListDataToJson(this);
}

@JsonSerializable()
class ClubDaysListResponse {
  final bool success;
  final String message;
  final ClubDaysListData data;

  ClubDaysListResponse({
    required this.success,
    required this.message,
    required this.data,
  });

  factory ClubDaysListResponse.fromJson(Map<String, dynamic> json) =>
      _$ClubDaysListResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ClubDaysListResponseToJson(this);
}

// ==================== Stripe Payment Models ====================
class StripeSetupIntentResponse {
  final bool success;
  final String clientSecret;
  final String customerId;

  StripeSetupIntentResponse({
    required this.success,
    required this.clientSecret,
    required this.customerId,
  });

  factory StripeSetupIntentResponse.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] is Map<String, dynamic>)
        ? json['data'] as Map<String, dynamic>
        : json;
    final secret =
        (data['clientSecret'] ??
                data['client_secret'] ??
                json['clientSecret'] ??
                json['client_secret'])
            ?.toString() ??
        '';
    final custId =
        (data['customerId'] ??
                data['customer_id'] ??
                data['stripe_customer_id'] ??
                data['stripeCustomerId'] ??
                json['customerId'] ??
                json['customer_id'] ??
                json['stripe_customer_id'])
            ?.toString() ??
        '';
    final isSuccess = json['success'] as bool? ?? true;
    return StripeSetupIntentResponse(
      success: isSuccess,
      clientSecret: secret,
      customerId: custId,
    );
  }

  Map<String, dynamic> toJson() => {
    'success': success,
    'clientSecret': clientSecret,
    'customerId': customerId,
  };
}

class StripeStorePaymentMethodRequest {
  final String paymentMethodId;
  final String stripeCustomerId;
  final bool isDefault;

  StripeStorePaymentMethodRequest({
    required this.paymentMethodId,
    required this.stripeCustomerId,
    this.isDefault = true,
  });

  Map<String, dynamic> toJson() => {
    'stripe_customer_id': stripeCustomerId,
    'stripe_payment_method_id': paymentMethodId,
    'is_default': isDefault,
  };

  factory StripeStorePaymentMethodRequest.fromJson(Map<String, dynamic> json) {
    return StripeStorePaymentMethodRequest(
      paymentMethodId:
          (json['stripe_payment_method_id'] ??
                  json['payment_method_id'] ??
                  json['paymentMethodId'])
              ?.toString() ??
          '',
      stripeCustomerId:
          (json['stripe_customer_id'] ??
                  json['stripeCustomerId'] ??
                  json['customer_id'] ??
                  json['customerId'])
              ?.toString() ??
          '',
      isDefault: json['is_default'] as bool? ?? true,
    );
  }
}

class StripeStorePaymentData {
  final int? id;
  final int? userId;
  final String? stripeCustomerId;
  final String? stripePaymentMethodId;
  final bool? isDefault;
  final bool? isDeleted;
  final String? createdAt;
  final String? updatedAt;

  StripeStorePaymentData({
    this.id,
    this.userId,
    this.stripeCustomerId,
    this.stripePaymentMethodId,
    this.isDefault,
    this.isDeleted,
    this.createdAt,
    this.updatedAt,
  });

  factory StripeStorePaymentData.fromJson(Map<String, dynamic> json) {
    return StripeStorePaymentData(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? ''),
      userId: json['user_id'] is int
          ? json['user_id'] as int
          : int.tryParse(json['user_id']?.toString() ?? ''),
      stripeCustomerId: json['stripe_customer_id']?.toString(),
      stripePaymentMethodId: json['stripe_payment_method_id']?.toString(),
      isDefault: json['is_default'] as bool? ?? (json['is_default'] == 1),
      isDeleted: json['is_deleted'] as bool? ?? (json['is_deleted'] == 1),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }
}

class StripeStorePaymentMethodResponse {
  final bool success;
  final String message;
  final StripeStorePaymentData? data;

  StripeStorePaymentMethodResponse({
    required this.success,
    required this.message,
    this.data,
  });

  factory StripeStorePaymentMethodResponse.fromJson(Map<String, dynamic> json) {
    return StripeStorePaymentMethodResponse(
      success:
          json['success'] as bool? ??
          (json['status'] == 'success' || json['status'] == 200),
      message:
          (json['message'] ?? json['msg'])?.toString() ??
          'Payment method saved successfully',
      data: json['data'] is Map<String, dynamic>
          ? StripeStorePaymentData.fromJson(
              json['data'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

@JsonSerializable()
class StripeCreateSubscriptionRequest {
  @JsonKey(name: 'stripe_payment_method_id')
  final String stripePaymentMethodId;

  @JsonKey(name: 'payment_method')
  final String paymentMethod;

  // Optional: Subscription items if backend needs them
  // The backend should ideally get items from saved services, but we can include if needed
  @JsonKey(name: 'items', includeIfNull: false)
  final List<Map<String, dynamic>>? items;

  StripeCreateSubscriptionRequest({
    required this.stripePaymentMethodId,
    required this.paymentMethod,
    this.items,
  });

  factory StripeCreateSubscriptionRequest.fromJson(Map<String, dynamic> json) =>
      _$StripeCreateSubscriptionRequestFromJson(json);

  Map<String, dynamic> toJson() =>
      _$StripeCreateSubscriptionRequestToJson(this);
}

@JsonSerializable()
class StripeCreateSubscriptionResponse {
  final bool success;
  final String message;

  @JsonKey(name: 'clientSecret', includeIfNull: false)
  final String? clientSecret; // For SCA if required

  @JsonKey(name: 'subscription_id', includeIfNull: false)
  final String? subscriptionId;

  @JsonKey(name: 'subscription_status', includeIfNull: false)
  final String? subscriptionStatus;

  StripeCreateSubscriptionResponse({
    required this.success,
    required this.message,
    this.clientSecret,
    this.subscriptionId,
    this.subscriptionStatus,
  });

  factory StripeCreateSubscriptionResponse.fromJson(
    Map<String, dynamic> json,
  ) => _$StripeCreateSubscriptionResponseFromJson(json);

  Map<String, dynamic> toJson() =>
      _$StripeCreateSubscriptionResponseToJson(this);
}

// Save Payment Information Request
// Note: This is used for multipart/form-data, so we don't use @JsonSerializable
// Instead, we'll build the form data manually in the repository
class SavePaymentInformationRequest {
  final String paymentMethod; // "Bank Transfer" | "Stripe" | "Paypal"
  final String? referenceNumber; // Required only for Bank Transfer
  final String? stripePaymentMethodId; // Required only for Stripe
  final String? paymentReceiptImagePath; // File path for Bank Transfer receipt
  final String? subscriptionId; // Required only when Add Club or Branch

  SavePaymentInformationRequest({
    required this.paymentMethod,
    this.referenceNumber,
    this.stripePaymentMethodId,
    this.paymentReceiptImagePath,
    this.subscriptionId,
  });

  /// Validate required fields based on payment method
  /// Throws [Exception] if validation fails
  void validate() {
    if (paymentMethod == 'Bank Transfer') {
      if (referenceNumber == null || referenceNumber!.isEmpty) {
        throw Exception('Reference number is required for Bank Transfer');
      }
      if (paymentReceiptImagePath == null || paymentReceiptImagePath!.isEmpty) {
        throw Exception('Payment receipt image is required for Bank Transfer');
      }
    } else if (paymentMethod == 'Stripe') {
      if (stripePaymentMethodId == null || stripePaymentMethodId!.isEmpty) {
        throw Exception('Stripe payment method ID is required for Stripe');
      }
    }
    // Note: PayPal validation will be added later
  }

  /// Convert to form fields map (excluding file)
  Map<String, String> toFormFields() {
    final fields = <String, String>{'payment_method': paymentMethod};

    if (referenceNumber != null && referenceNumber!.isNotEmpty) {
      fields['reference_number'] = referenceNumber!;
    }

    if (stripePaymentMethodId != null && stripePaymentMethodId!.isNotEmpty) {
      fields['stripe_payment_method_id'] = stripePaymentMethodId!;
    }

    if (subscriptionId != null && subscriptionId!.isNotEmpty) {
      fields['subscription_id'] = subscriptionId!;
    }

    return fields;
  }
}

// ==================== Site Settings Models ====================
@JsonSerializable()
class SiteSettingResponse {
  final bool success;
  final String message;
  final SiteSettingData data;

  @JsonKey(name: 'authUser')
  final Map<String, dynamic>? authUser;

  SiteSettingResponse({
    required this.success,
    required this.message,
    required this.data,
    this.authUser,
  });

  factory SiteSettingResponse.fromJson(Map<String, dynamic> json) =>
      _$SiteSettingResponseFromJson(json);

  Map<String, dynamic> toJson() => _$SiteSettingResponseToJson(this);
}

@JsonSerializable()
class SiteSettingData {
  final int id;

  @JsonKey(name: 'base_url')
  final String? baseUrl;

  @JsonKey(name: 'backend_base_url')
  final String? backendBaseUrl;

  @JsonKey(name: 'site_access_reminder_time')
  final String? siteAccessReminderTime;

  @JsonKey(name: 'free_trial_for_paid_services')
  final String? freeTrialForPaidServices;

  @JsonKey(name: 'allow_booking_cancellation_before')
  final String? allowBookingCancellationBefore;

  @JsonKey(name: 'referrals_discount_validity')
  final String? referralsDiscountValidity;

  @JsonKey(name: 'referrals_rewards')
  final String? referralsRewards;

  @JsonKey(name: 'japan_consumption_tax')
  final String? japanConsumptionTax;

  @JsonKey(name: 'japan_tax_registration_number')
  final String? japanTaxRegistrationNumber;

  @JsonKey(name: 'image_upload_max_size_free_user')
  final String? imageUploadMaxSizeFreeUser;

  @JsonKey(name: 'image_upload_max_size_paid_user')
  final String? imageUploadMaxSizePaidUser;

  @JsonKey(name: 'applicable_currency')
  final String? applicableCurrency;

  @JsonKey(name: 'platform_fees_currency')
  final String? platformFeesCurrency;

  @JsonKey(name: 'is_feedback_review')
  final int? isFeedbackReview;

  // Stripe Settings
  @JsonKey(name: 'stripe_api_key')
  final String? stripeApiKey; // Publishable Key

  @JsonKey(name: 'stripe_secret_key')
  final String? stripeSecretKey;

  @JsonKey(name: 'stripe_is_enabled')
  final int? stripeIsEnabled;

  // PayPal Settings
  @JsonKey(name: 'paypal_id')
  final String? paypalClientId; // Maps to paypal_id from API

  @JsonKey(name: 'paypal_secret_key')
  final String? paypalSecretKey;

  @JsonKey(name: 'paypal_is_enabled')
  final int? paypalIsEnabled;

  @JsonKey(name: 'paypal_url')
  final String? paypalUrl;

  // Bank Transfer Settings
  @JsonKey(name: 'bank_transfer_account_name')
  final String? bankAccountName;

  @JsonKey(name: 'bank_transfer_bank_name')
  final String? bankName;

  @JsonKey(name: 'bank_transfer_branch_name')
  final String? bankBranchName;

  @JsonKey(name: 'bank_transfer_account_type')
  final String? bankAccountType;

  @JsonKey(name: 'bank_transfer_swift_code')
  final String? bankSwiftCode;

  @JsonKey(name: 'bank_transfer_ifsc_code')
  final String? bankIfscCode;

  @JsonKey(name: 'bank_transfer_account_number')
  final String? bankAccountNumber;

  @JsonKey(name: 'bank_transfer_is_enabled')
  final int? bankTransferIsEnabled;

  @JsonKey(name: 'financial_year_start')
  final String? financialYearStart;

  @JsonKey(name: 'financial_year_end')
  final String? financialYearEnd;

  @JsonKey(name: 'booking_commission')
  final String? bookingCommission;

  @JsonKey(name: 'event_commission')
  final String? eventCommission;

  @JsonKey(name: 'sponsorship_commission')
  final String? sponsorshipCommission;

  @JsonKey(name: 'merchandise_commission')
  final String? merchandiseCommission;

  @JsonKey(name: 'repair_order_commission')
  final String? repairOrderCommission;

  @JsonKey(name: 'subscription_discount')
  final String? subscriptionDiscount;

  @JsonKey(name: 'default_date_format')
  final String? defaultDateFormat;

  @JsonKey(name: 'minimum_previlege_slot_time')
  final int? minimumPrevilegeSlotTime;

  @JsonKey(name: 'waiting_booking_confirmation_before_hours')
  final int? waitingBookingConfirmationBeforeHours;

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

  SiteSettingData({
    required this.id,
    this.baseUrl,
    this.backendBaseUrl,
    this.siteAccessReminderTime,
    this.freeTrialForPaidServices,
    this.allowBookingCancellationBefore,
    this.referralsDiscountValidity,
    this.referralsRewards,
    this.japanConsumptionTax,
    this.japanTaxRegistrationNumber,
    this.imageUploadMaxSizeFreeUser,
    this.imageUploadMaxSizePaidUser,
    this.applicableCurrency,
    this.platformFeesCurrency,
    this.isFeedbackReview,
    this.stripeApiKey,
    this.stripeSecretKey,
    this.stripeIsEnabled,
    this.paypalClientId,
    this.paypalSecretKey,
    this.paypalIsEnabled,
    this.paypalUrl,
    this.bankAccountName,
    this.bankName,
    this.bankBranchName,
    this.bankAccountType,
    this.bankSwiftCode,
    this.bankIfscCode,
    this.bankAccountNumber,
    this.bankTransferIsEnabled,
    this.financialYearStart,
    this.financialYearEnd,
    this.bookingCommission,
    this.eventCommission,
    this.sponsorshipCommission,
    this.merchandiseCommission,
    this.repairOrderCommission,
    this.subscriptionDiscount,
    this.defaultDateFormat,
    this.minimumPrevilegeSlotTime,
    this.waitingBookingConfirmationBeforeHours,
    this.utilizationBelow50BackgroundColor,
    this.utilizationBelow50TextColor,
    this.utilization50To75BackgroundColor,
    this.utilization50To75TextColor,
    this.utilizationAbove75BackgroundColor,
    this.utilizationAbove75TextColor,
  });

  factory SiteSettingData.fromJson(Map<String, dynamic> json) =>
      _$SiteSettingDataFromJson(json);

  Map<String, dynamic> toJson() => _$SiteSettingDataToJson(this);

  SiteSettingData copyWith({
    int? id,
    String? baseUrl,
    String? backendBaseUrl,
    String? siteAccessReminderTime,
    String? freeTrialForPaidServices,
    String? allowBookingCancellationBefore,
    String? referralsDiscountValidity,
    String? referralsRewards,
    String? japanConsumptionTax,
    String? japanTaxRegistrationNumber,
    String? imageUploadMaxSizeFreeUser,
    String? imageUploadMaxSizePaidUser,
    String? applicableCurrency,
    String? platformFeesCurrency,
    int? isFeedbackReview,
    String? stripeApiKey,
    String? stripeSecretKey,
    int? stripeIsEnabled,
    String? paypalClientId,
    String? paypalSecretKey,
    int? paypalIsEnabled,
    String? paypalUrl,
    String? bankAccountName,
    String? bankName,
    String? bankBranchName,
    String? bankAccountType,
    String? bankSwiftCode,
    String? bankIfscCode,
    String? bankAccountNumber,
    int? bankTransferIsEnabled,
    String? financialYearStart,
    String? financialYearEnd,
    String? bookingCommission,
    String? eventCommission,
    String? sponsorshipCommission,
    String? merchandiseCommission,
    String? repairOrderCommission,
    String? subscriptionDiscount,
    String? defaultDateFormat,
    int? minimumPrevilegeSlotTime,
    int? waitingBookingConfirmationBeforeHours,
    String? utilizationBelow50BackgroundColor,
    String? utilizationBelow50TextColor,
    String? utilization50To75BackgroundColor,
    String? utilization50To75TextColor,
    String? utilizationAbove75BackgroundColor,
    String? utilizationAbove75TextColor,
  }) {
    return SiteSettingData(
      id: id ?? this.id,
      baseUrl: baseUrl ?? this.baseUrl,
      backendBaseUrl: backendBaseUrl ?? this.backendBaseUrl,
      siteAccessReminderTime:
          siteAccessReminderTime ?? this.siteAccessReminderTime,
      freeTrialForPaidServices:
          freeTrialForPaidServices ?? this.freeTrialForPaidServices,
      allowBookingCancellationBefore:
          allowBookingCancellationBefore ?? this.allowBookingCancellationBefore,
      referralsDiscountValidity:
          referralsDiscountValidity ?? this.referralsDiscountValidity,
      referralsRewards: referralsRewards ?? this.referralsRewards,
      japanConsumptionTax: japanConsumptionTax ?? this.japanConsumptionTax,
      japanTaxRegistrationNumber:
          japanTaxRegistrationNumber ?? this.japanTaxRegistrationNumber,
      imageUploadMaxSizeFreeUser:
          imageUploadMaxSizeFreeUser ?? this.imageUploadMaxSizeFreeUser,
      imageUploadMaxSizePaidUser:
          imageUploadMaxSizePaidUser ?? this.imageUploadMaxSizePaidUser,
      applicableCurrency: applicableCurrency ?? this.applicableCurrency,
      platformFeesCurrency: platformFeesCurrency ?? this.platformFeesCurrency,
      isFeedbackReview: isFeedbackReview ?? this.isFeedbackReview,
      stripeApiKey: stripeApiKey ?? this.stripeApiKey,
      stripeSecretKey: stripeSecretKey ?? this.stripeSecretKey,
      stripeIsEnabled: stripeIsEnabled ?? this.stripeIsEnabled,
      paypalClientId: paypalClientId ?? this.paypalClientId,
      paypalSecretKey: paypalSecretKey ?? this.paypalSecretKey,
      paypalIsEnabled: paypalIsEnabled ?? this.paypalIsEnabled,
      paypalUrl: paypalUrl ?? this.paypalUrl,
      bankAccountName: bankAccountName ?? this.bankAccountName,
      bankName: bankName ?? this.bankName,
      bankBranchName: bankBranchName ?? this.bankBranchName,
      bankAccountType: bankAccountType ?? this.bankAccountType,
      bankSwiftCode: bankSwiftCode ?? this.bankSwiftCode,
      bankIfscCode: bankIfscCode ?? this.bankIfscCode,
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      bankTransferIsEnabled:
          bankTransferIsEnabled ?? this.bankTransferIsEnabled,
      financialYearStart: financialYearStart ?? this.financialYearStart,
      financialYearEnd: financialYearEnd ?? this.financialYearEnd,
      bookingCommission: bookingCommission ?? this.bookingCommission,
      eventCommission: eventCommission ?? this.eventCommission,
      sponsorshipCommission:
          sponsorshipCommission ?? this.sponsorshipCommission,
      merchandiseCommission:
          merchandiseCommission ?? this.merchandiseCommission,
      repairOrderCommission:
          repairOrderCommission ?? this.repairOrderCommission,
      subscriptionDiscount: subscriptionDiscount ?? this.subscriptionDiscount,
      defaultDateFormat: defaultDateFormat ?? this.defaultDateFormat,
      minimumPrevilegeSlotTime:
          minimumPrevilegeSlotTime ?? this.minimumPrevilegeSlotTime,
      waitingBookingConfirmationBeforeHours:
          waitingBookingConfirmationBeforeHours ??
          this.waitingBookingConfirmationBeforeHours,
      utilizationBelow50BackgroundColor:
          utilizationBelow50BackgroundColor ??
          this.utilizationBelow50BackgroundColor,
      utilizationBelow50TextColor:
          utilizationBelow50TextColor ?? this.utilizationBelow50TextColor,
      utilization50To75BackgroundColor:
          utilization50To75BackgroundColor ??
          this.utilization50To75BackgroundColor,
      utilization50To75TextColor:
          utilization50To75TextColor ?? this.utilization50To75TextColor,
      utilizationAbove75BackgroundColor:
          utilizationAbove75BackgroundColor ??
          this.utilizationAbove75BackgroundColor,
      utilizationAbove75TextColor:
          utilizationAbove75TextColor ?? this.utilizationAbove75TextColor,
    );
  }
}

@JsonSerializable()
class ClubOperationalDetail {
  @JsonKey(name: 'open_days')
  final String openDays;

  @JsonKey(name: 'club_start_time')
  final String clubStartTime;

  @JsonKey(name: 'club_end_time')
  final String clubEndTime;

  ClubOperationalDetail({
    required this.openDays,
    required this.clubStartTime,
    required this.clubEndTime,
  });

  factory ClubOperationalDetail.fromJson(Map<String, dynamic> json) =>
      _$ClubOperationalDetailFromJson(json);

  Map<String, dynamic> toJson() => _$ClubOperationalDetailToJson(this);
}

@JsonSerializable()
class ClubSignupRequest {
  @JsonKey(name: 'club_name')
  final String clubName;

  @JsonKey(name: 'no_of_users')
  final int noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int isAddressSameAsUser;

  @JsonKey(name: 'address_line1')
  final String? addressLine1;

  @JsonKey(name: 'address_line2')
  final String? addressLine2;

  final String? city;
  final String? state;
  final String? zipcode;
  final String? country;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int isContactDetailsSameAsUser;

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

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'sports_is_same_as_user')
  final int sportsIsSameAsUser;

  @JsonKey(name: 'sports_names')
  final List<String> sportsNames;

  @JsonKey(name: 'operational_details')
  final List<ClubOperationalDetail> operationalDetails;

  @JsonKey(
    name: 'no_of_branches',
  ) // Kept based on previous assumption, though user payload didn't explicitly show it, it might still be needed or ignored.
  final String? noOfBranches;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  ClubSignupRequest({
    required this.clubName,
    required this.noOfUsers,
    required this.isAddressSameAsUser,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.zipcode,
    this.country,
    required this.isContactDetailsSameAsUser,
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    required this.sportsIsSameAsUser,
    required this.sportsNames,
    required this.operationalDetails,
    this.noOfBranches,
    this.timeZone,
  });

  Map<String, dynamic> toJson() => _$ClubSignupRequestToJson(this);
}

@JsonSerializable()
class ClubBranchSignupRequest {
  @JsonKey(name: 'club_id')
  final int clubId;

  @JsonKey(name: 'branch_name')
  final String branchName;

  @JsonKey(name: 'no_of_users')
  final int noOfUsers;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int isAddressSameAsUser;

  @JsonKey(name: 'address_line1')
  final String? addressLine1;

  @JsonKey(name: 'address_line2')
  final String? addressLine2;

  final String? city;
  final String? state;
  final String? zipcode;
  final String? country;

  @JsonKey(name: 'is_contact_details_is_same_user')
  final int isContactDetailsSameAsUser;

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

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'sports_is_same_as_user')
  final int sportsIsSameAsUser;

  @JsonKey(name: 'sports_names')
  final List<String> sportsNames;

  @JsonKey(name: 'operational_details')
  final List<ClubOperationalDetail> operationalDetails;

  ClubBranchSignupRequest({
    required this.clubId,
    required this.branchName,
    required this.noOfUsers,
    required this.isAddressSameAsUser,
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.zipcode,
    this.country,
    required this.isContactDetailsSameAsUser,
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    required this.sportsIsSameAsUser,
    required this.sportsNames,
    required this.operationalDetails,
  });

  Map<String, dynamic> toJson() => _$ClubBranchSignupRequestToJson(this);
}

// ==================== Membership Age Groups ====================

class MstMembershipAgeGroup {
  final int id;
  final String name;
  final int isActive;
  final int isDeleted;
  final String createdAt;
  final String updatedAt;

  MstMembershipAgeGroup({
    required this.id,
    required this.name,
    required this.isActive,
    required this.isDeleted,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MstMembershipAgeGroup.fromJson(Map<String, dynamic> json) {
    return MstMembershipAgeGroup(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      name: json['name'] ?? '',
      isActive: json['is_active'] is int
          ? json['is_active']
          : int.tryParse(json['is_active']?.toString() ?? '0') ?? 0,
      isDeleted: json['is_deleted'] is int
          ? json['is_deleted']
          : int.tryParse(json['is_deleted']?.toString() ?? '0') ?? 0,
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'] ?? '',
    );
  }
}

class MstMembershipAgeGroupListResponse {
  final int currentPage;
  final List<MstMembershipAgeGroup> data;
  final String? firstPageUrl;
  final int? from;
  final int lastPage;
  final String? lastPageUrl;
  final String? nextPageUrl;
  final String? path;
  final int perPage;
  final String? prevPageUrl;
  final int? to;
  final int total;

  MstMembershipAgeGroupListResponse({
    required this.currentPage,
    required this.data,
    this.firstPageUrl,
    this.from,
    required this.lastPage,
    this.lastPageUrl,
    this.nextPageUrl,
    this.path,
    required this.perPage,
    this.prevPageUrl,
    this.to,
    required this.total,
  });

  factory MstMembershipAgeGroupListResponse.fromJson(
    Map<String, dynamic> json,
  ) {
    // Handle nested 'data' field structure which is common in Laravel pagination
    final paginationData = json['data'] is Map<String, dynamic>
        ? json['data']
        : json;

    return MstMembershipAgeGroupListResponse(
      currentPage: paginationData['current_page'] ?? 1,
      data:
          (paginationData['data'] as List<dynamic>?)
              ?.map(
                (e) =>
                    MstMembershipAgeGroup.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          [],
      firstPageUrl: paginationData['first_page_url'],
      from: paginationData['from'],
      lastPage: paginationData['last_page'] ?? 1,
      lastPageUrl: paginationData['last_page_url'],
      nextPageUrl: paginationData['next_page_url'],
      path: paginationData['path'],
      perPage: paginationData['per_page'] ?? 10,
      prevPageUrl: paginationData['prev_page_url'],
      to: paginationData['to'],
      total: paginationData['total'] ?? 0,
    );
  }
}
// ==================== Member Registration Models ====================

@JsonSerializable()
class PracticePlanRequest {
  @JsonKey(name: 'practice_day')
  final String practiceDay;

  @JsonKey(name: 'practice_start_time')
  final String practiceStartTime;

  @JsonKey(name: 'practice_end_time')
  final String practiceEndTime;

  PracticePlanRequest({
    required this.practiceDay,
    required this.practiceStartTime,
    required this.practiceEndTime,
  });

  factory PracticePlanRequest.fromJson(Map<String, dynamic> json) =>
      _$PracticePlanRequestFromJson(json);

  Map<String, dynamic> toJson() => _$PracticePlanRequestToJson(this);
}

@JsonSerializable()
class MemberRoleSignupRequest {
  @JsonKey(name: 'preferred_club')
  final List<int> preferredClub;

  final String? distance;

  @JsonKey(name: 'distance_range')
  final num? distanceRange;

  @JsonKey(name: 'distance_unit')
  final String? distanceUnit;

  @JsonKey(name: 'is_employer_support_health_benefits')
  final int isEmployerSupportHealthBenefits;

  @JsonKey(name: 'hr_firstname')
  final String? hrFirstname;

  @JsonKey(name: 'hr_lastname')
  final String? hrLastname;

  @JsonKey(name: 'hr_emailid')
  final String? hrEmailid;

  @JsonKey(name: 'employer_id')
  final int? employerId;

  @JsonKey(name: 'new_employer_name')
  final String? newEmployerName;

  @JsonKey(name: 'hr_designation')
  final String? hrDesignation;

  @JsonKey(name: 'hr_department')
  final String? hrDepartment;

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

  @JsonKey(name: 'company_website')
  final String? companyWebsite;

  @JsonKey(name: 'contact_date')
  final String? contactDate;

  @JsonKey(name: 'practice_plans')
  final List<PracticePlanRequest> practicePlans;

  MemberRoleSignupRequest({
    required this.preferredClub,
    this.distance,
    this.distanceRange,
    this.distanceUnit,
    required this.isEmployerSupportHealthBenefits,
    this.hrFirstname,
    this.hrLastname,
    this.hrEmailid,
    this.employerId,
    this.newEmployerName,
    this.hrDesignation,
    this.hrDepartment,
    this.designation,
    this.department,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.companyWebsite,
    this.contactDate,
    required this.practicePlans,
  });

  factory MemberRoleSignupRequest.fromJson(Map<String, dynamic> json) =>
      _$MemberRoleSignupRequestFromJson(json);

  Map<String, dynamic> toJson() => _$MemberRoleSignupRequestToJson(this);
}

@JsonSerializable()
class FamilyMemberRequest {
  final String firstname;
  final String lastname;
  final String email;
  final String dob;
  final String gender;

  @JsonKey(name: 'designation')
  final String? designation;

  @JsonKey(name: 'department')
  final String? department;

  @JsonKey(name: 'mobile_phone_ext')
  final String? mobilePhoneExt;

  @JsonKey(name: 'mobile_phone')
  final String? mobilePhone;

  @JsonKey(name: 'office_phone_ext')
  final String? officePhoneExt;

  @JsonKey(name: 'office_phone')
  final String? officePhone;

  @JsonKey(name: 'membership_type')
  final String membershipType;

  @JsonKey(name: 'sports_interested_in')
  final List<String> sportsInterestedIn;

  @JsonKey(name: 'is_address_is_same_as_user')
  final int isAddressSameAsUser;

  @JsonKey(name: 'zip_code')
  final String? zipCode;
  final String? city;
  final String? state;
  final String? country;

  @JsonKey(name: 'address_line_1')
  final String? addressLine1;

  @JsonKey(name: 'address_line_2')
  final String? addressLine2;

  @JsonKey(name: 'address_line_3')
  final String? addressLine3;

  @JsonKey(name: 'time_zone')
  final String? timeZone;

  @JsonKey(name: 'is_practice_plan_same_main_member')
  final int isPracticePlanSameAsMainMember;

  @JsonKey(name: 'practice_plans')
  final List<PracticePlanRequest>? practicePlans;

  @JsonKey(name: 'is_preferred_clubs_same_main_member')
  final int isPreferredClubsSameAsMainMember;

  @JsonKey(name: 'distance_range')
  final num? distanceRange;

  @JsonKey(name: 'distance_unit')
  final String? distanceUnit;

  @JsonKey(name: 'preferred_club')
  final List<int>? preferredClub;

  @JsonKey(name: 'skill_level')
  final String? skillLevel;

  @JsonKey(name: 'language_spoken')
  final String? languageSpoken;

  @JsonKey(name: 'medical_notes')
  final String? medicalNotes;

  FamilyMemberRequest({
    required this.firstname,
    required this.lastname,
    required this.email,
    required this.dob,
    required this.gender,
    this.designation,
    this.department,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.officePhoneExt,
    this.officePhone,
    required this.membershipType,
    required this.sportsInterestedIn,
    required this.isAddressSameAsUser,
    this.zipCode,
    this.city,
    this.state,
    this.country,
    this.addressLine1,
    this.addressLine2,
    this.addressLine3,
    this.timeZone,
    required this.isPracticePlanSameAsMainMember,
    this.practicePlans,
    required this.isPreferredClubsSameAsMainMember,
    this.distanceRange,
    this.distanceUnit,
    this.preferredClub,
    this.skillLevel,
    this.languageSpoken,
    this.medicalNotes,
  });

  factory FamilyMemberRequest.fromJson(Map<String, dynamic> json) =>
      _$FamilyMemberRequestFromJson(json);

  Map<String, dynamic> toJson() => _$FamilyMemberRequestToJson(this);
}

@JsonSerializable()
class FamilyMemberSignupRequest {
  @JsonKey(name: 'family_members')
  final List<FamilyMemberRequest> familyMembers;

  FamilyMemberSignupRequest({required this.familyMembers});

  factory FamilyMemberSignupRequest.fromJson(Map<String, dynamic> json) =>
      _$FamilyMemberSignupRequestFromJson(json);

  Map<String, dynamic> toJson() => _$FamilyMemberSignupRequestToJson(this);
}

@JsonSerializable()
class ChooseMembershipTypeRequest {
  @JsonKey(name: 'membership_type')
  final String membershipType;

  ChooseMembershipTypeRequest({required this.membershipType});

  factory ChooseMembershipTypeRequest.fromJson(Map<String, dynamic> json) =>
      _$ChooseMembershipTypeRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ChooseMembershipTypeRequestToJson(this);
}

// Profile Subscription Models
@JsonSerializable()
class MembershipPlanDetails {
  final int id;
  @JsonKey(name: 'user_role')
  final String? userRole;
  @JsonKey(name: 'icon_name')
  final String? iconName;
  final String? name;
  @JsonKey(name: 'name_slug')
  final String? nameSlug;
  @JsonKey(name: 'service_type')
  final String? serviceType;
  @JsonKey(name: 'description_1')
  final String? description1;
  @JsonKey(name: 'description_2')
  final String? description2;
  final String? duration;
  final String? amount;
  @JsonKey(name: 'image_url')
  final String? imageUrl;

  MembershipPlanDetails({
    required this.id,
    this.userRole,
    this.iconName,
    this.name,
    this.nameSlug,
    this.serviceType,
    this.description1,
    this.description2,
    this.duration,
    this.amount,
    this.imageUrl,
  });

  factory MembershipPlanDetails.fromJson(Map<String, dynamic> json) =>
      _$MembershipPlanDetailsFromJson(json);

  Map<String, dynamic> toJson() => _$MembershipPlanDetailsToJson(this);
}

@JsonSerializable()
class SubscriptionDetail {
  final int id;
  @JsonKey(name: 'subscription_id')
  final int? subscriptionId;
  @JsonKey(name: 'membership_name_slug')
  final String? membershipNameSlug;
  @JsonKey(name: 'subscription_amount')
  final String? subscriptionAmount;
  @JsonKey(name: 'item_qty')
  final int? itemQty;
  @JsonKey(name: 'item_subscription_status')
  final String? itemSubscriptionStatus;
  @JsonKey(name: 'membership_plan_details')
  final MembershipPlanDetails? membershipPlanDetails;

  SubscriptionDetail({
    required this.id,
    this.subscriptionId,
    this.membershipNameSlug,
    this.subscriptionAmount,
    this.itemQty,
    this.itemSubscriptionStatus,
    this.membershipPlanDetails,
  });

  factory SubscriptionDetail.fromJson(Map<String, dynamic> json) =>
      _$SubscriptionDetailFromJson(json);

  Map<String, dynamic> toJson() => _$SubscriptionDetailToJson(this);
}

@JsonSerializable()
class PaidSubscription {
  final int id;
  @JsonKey(name: 'subscription_start_date')
  final String? subscriptionStartDate;
  @JsonKey(name: 'subscription_end_date')
  final String? subscriptionEndDate;
  @JsonKey(name: 'subscription_status')
  final String? subscriptionStatus;
  @JsonKey(name: 'payment_status')
  final String? paymentStatus;
  @JsonKey(name: 'payment_method')
  final String? paymentMethod;
  @JsonKey(name: 'payment_date')
  final String? paymentDate;
  @JsonKey(name: 'total_amount_including_tax')
  final String? totalAmountIncludingTax;
  @JsonKey(name: 'subscription_detail')
  final List<SubscriptionDetail>? subscriptionDetail;

  PaidSubscription({
    required this.id,
    this.subscriptionStartDate,
    this.subscriptionEndDate,
    this.subscriptionStatus,
    this.paymentStatus,
    this.paymentMethod,
    this.paymentDate,
    this.totalAmountIncludingTax,
    this.subscriptionDetail,
  });

  factory PaidSubscription.fromJson(Map<String, dynamic> json) =>
      _$PaidSubscriptionFromJson(json);

  Map<String, dynamic> toJson() => _$PaidSubscriptionToJson(this);
}

@JsonSerializable()
class UnpaidSubscription {
  final int id;
  @JsonKey(name: 'user_role')
  final String? userRole;
  @JsonKey(name: 'icon_name')
  final String? iconName;
  final String? name;
  @JsonKey(name: 'name_slug')
  final String? nameSlug;
  @JsonKey(name: 'description_1')
  final String? description1;
  @JsonKey(name: 'description_2')
  final String? description2;
  final String? duration;
  final String? amount;
  @JsonKey(name: 'image_url')
  final String? imageUrl;

  UnpaidSubscription({
    required this.id,
    this.userRole,
    this.iconName,
    this.name,
    this.nameSlug,
    this.description1,
    this.description2,
    this.duration,
    this.amount,
    this.imageUrl,
  });

  factory UnpaidSubscription.fromJson(Map<String, dynamic> json) =>
      _$UnpaidSubscriptionFromJson(json);

  Map<String, dynamic> toJson() => _$UnpaidSubscriptionToJson(this);
}

@JsonSerializable()
class ProfileSubscriptionData {
  @JsonKey(name: 'paid_subscriptions')
  final List<PaidSubscription>? paidSubscriptions;
  @JsonKey(name: 'unpaid_subscriptions')
  final List<UnpaidSubscription>? unpaidSubscriptions;

  /// When true, the backend returned an unexpected shape (e.g. `data` was a list),
  /// so the client could not parse subscriptions reliably.
  @JsonKey(includeFromJson: false, includeToJson: false)
  final bool unsupportedFormat;

  ProfileSubscriptionData({
    this.paidSubscriptions,
    this.unpaidSubscriptions,
    this.unsupportedFormat = false,
  });

  factory ProfileSubscriptionData.fromJson(Map<String, dynamic> json) =>
      _$ProfileSubscriptionDataFromJson(json);

  Map<String, dynamic> toJson() => _$ProfileSubscriptionDataToJson(this);
}

@JsonSerializable()
class ProfileSubscriptionResponse {
  final bool? success;
  final ProfileSubscriptionData? data;

  ProfileSubscriptionResponse({this.success, this.data});

  factory ProfileSubscriptionResponse.fromJson(Map<String, dynamic> json) =>
      _$ProfileSubscriptionResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ProfileSubscriptionResponseToJson(this);
}

@JsonSerializable()
class BankDetailsData {
  @JsonKey(name: 'account_name')
  final String? accountName;
  @JsonKey(name: 'bank_name')
  final String? bankName;
  @JsonKey(name: 'branch_name')
  final String? branchName;
  @JsonKey(name: 'account_type')
  final String? accountType;
  @JsonKey(name: 'account_number')
  final String? accountNumber;
  @JsonKey(name: 'swift_code')
  final String? swiftCode;
  @JsonKey(name: 'ifsc_code')
  final String? ifscCode;
  @JsonKey(name: 'stripe_id')
  final String? stripeId;
  @JsonKey(name: 'stripe_secret_key')
  final String? stripeSecretKey;
  @JsonKey(name: 'paypal_id')
  final String? paypalId;
  @JsonKey(name: 'paypal_url')
  final String? paypalUrl;
  @JsonKey(name: 'zelle_id')
  final String? zelleId;
  @JsonKey(name: 'bank_passbook')
  final String? bankPassbook;

  /// Fully-qualified URL for bank passbook image (when API provides it)
  @JsonKey(name: 'bank_passbook_url')
  final String? bankPassbookUrl;

  BankDetailsData({
    this.accountName,
    this.bankName,
    this.branchName,
    this.accountType,
    this.accountNumber,
    this.swiftCode,
    this.ifscCode,
    this.stripeId,
    this.stripeSecretKey,
    this.paypalId,
    this.paypalUrl,
    this.zelleId,
    this.bankPassbook,
    this.bankPassbookUrl,
  });

  factory BankDetailsData.fromJson(Map<String, dynamic> json) =>
      _$BankDetailsDataFromJson(json);

  Map<String, dynamic> toJson() => _$BankDetailsDataToJson(this);
}

class StripePaymentMethodItem {
  final int? id;
  final int? userId;
  final String? stripeCustomerId;
  final String? stripePaymentMethodId;
  final String? customerName;
  final String? customerEmail;
  final String? cardBrand;
  final String? cardLast4;
  final int? cardExpMonth;
  final int? cardExpYear;

  StripePaymentMethodItem({
    this.id,
    this.userId,
    this.stripeCustomerId,
    this.stripePaymentMethodId,
    this.customerName,
    this.customerEmail,
    this.cardBrand,
    this.cardLast4,
    this.cardExpMonth,
    this.cardExpYear,
  });

  factory StripePaymentMethodItem.fromJson(Map<String, dynamic> json) {
    return StripePaymentMethodItem(
      id: _toIntNullable(json['id']),
      userId: _toIntNullable(json['user_id']),
      stripeCustomerId: json['stripe_customer_id']?.toString(),
      stripePaymentMethodId: json['stripe_payment_method_id']?.toString(),
      customerName: json['customer_name']?.toString(),
      customerEmail: json['customer_email']?.toString(),
      cardBrand: json['card_brand']?.toString(),
      cardLast4: json['card_last4']?.toString(),
      cardExpMonth: _toIntNullable(json['card_exp_month']),
      cardExpYear: _toIntNullable(json['card_exp_year']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'stripe_customer_id': stripeCustomerId,
    'stripe_payment_method_id': stripePaymentMethodId,
    'customer_name': customerName,
    'customer_email': customerEmail,
    'card_brand': cardBrand,
    'card_last4': cardLast4,
    'card_exp_month': cardExpMonth,
    'card_exp_year': cardExpYear,
  };

  static int? _toIntNullable(dynamic val) {
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val);
    return null;
  }
}

// ==================== Nearby Branches Models ====================

class NearbyBranchItem {
  final int id;
  final int clubId;
  final String branchName;
  final String clubName;
  final double? latitude;
  final double? longitude;
  final double? distance;

  NearbyBranchItem({
    required this.id,
    required this.clubId,
    required this.branchName,
    required this.clubName,
    this.latitude,
    this.longitude,
    this.distance,
  });

  factory NearbyBranchItem.fromJson(Map<String, dynamic> json) {
    final address = json['address'] as Map<String, dynamic>?;
    final coordinates = json['coordinates'] as Map<String, dynamic>?;
    final latValue =
        address?['latitude'] ?? coordinates?['latitude'] ?? json['latitude'];
    final lonValue =
        address?['longitude'] ?? coordinates?['longitude'] ?? json['longitude'];

    return NearbyBranchItem(
      id: (json['id'] ?? json['branch_id'] as num?)?.toInt() ?? 0,
      clubId:
          (json['club_id'] as num?)?.toInt() ??
          (json['club_parent_id'] as num?)?.toInt() ??
          0,
      branchName: (json['branch_name'] ?? json['club_name'] ?? '') as String,
      clubName: (json['club_name'] ?? '') as String,
      latitude: latValue != null ? double.tryParse(latValue.toString()) : null,
      longitude: lonValue != null ? double.tryParse(lonValue.toString()) : null,
      distance: (json['distance'] ?? json['distance_miles']) != null
          ? double.tryParse(
              (json['distance'] ?? json['distance_miles']).toString(),
            )
          : null,
    );
  }
}

class NearbyBranchesResponse {
  final bool success;
  final String message;
  final List<NearbyBranchItem> branches;
  final double? userLatitude;
  final double? userLongitude;
  final int totalBranches;

  NearbyBranchesResponse({
    required this.success,
    required this.message,
    required this.branches,
    this.userLatitude,
    this.userLongitude,
    required this.totalBranches,
  });

  factory NearbyBranchesResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    final userLocation = data?['user_location'] as Map<String, dynamic>?;
    final branchList = data?['branches'] as List<dynamic>? ?? [];
    return NearbyBranchesResponse(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      branches: branchList
          .map((e) => NearbyBranchItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      userLatitude: userLocation?['latitude'] != null
          ? double.tryParse(userLocation!['latitude'].toString())
          : null,
      userLongitude: userLocation?['longitude'] != null
          ? double.tryParse(userLocation!['longitude'].toString())
          : null,
      totalBranches: (data?['total_branches'] as num?)?.toInt() ?? 0,
    );
  }
}

// Corporate List Search
class CorporateSearchResult {
  final int userId;
  final String employerName;
  final String hrFirstname;
  final String hrLastname;
  final String hrEmailid;

  CorporateSearchResult({
    required this.userId,
    required this.employerName,
    required this.hrFirstname,
    required this.hrLastname,
    required this.hrEmailid,
  });

  factory CorporateSearchResult.fromJson(Map<String, dynamic> json) {
    return CorporateSearchResult(
      userId: (json['user_id'] as num?)?.toInt() ?? 0,
      employerName: json['employer_name'] as String? ?? '',
      hrFirstname: json['hr_firstname'] as String? ?? '',
      hrLastname: json['hr_lastname'] as String? ?? '',
      hrEmailid: json['hr_emailid'] as String? ?? '',
    );
  }
}

class CorporateListResponse {
  final bool success;
  final List<CorporateSearchResult> data;

  CorporateListResponse({required this.success, required this.data});

  factory CorporateListResponse.fromJson(Map<String, dynamic> json) {
    final list = json['data'] as List<dynamic>? ?? [];
    return CorporateListResponse(
      success: json['success'] as bool? ?? false,
      data: list
          .map((e) => CorporateSearchResult.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

// ==================== Referrals ====================

class Referral {
  final int? id; //
  final String referralName; //
  final String referralEmail; //
  final String? referredBy; //
  final String? referredDate; //
  final String status; //
  final String? subscribedDate; //
  final String? referralLink; //
  final String? fileName; //
  final String? fileUrl; //
  final String? createdByName; //

  Referral({
    this.id,
    required this.referralName,
    required this.referralEmail,
    this.referredBy,
    this.referredDate,
    required this.status,
    this.subscribedDate,
    this.referralLink,
    this.fileName,
    this.fileUrl,
    this.createdByName,
  });

  factory Referral.fromJson(Map<String, dynamic> json) {
    // Map status from int to String if necessary
    String statusStr = json['status']?.toString() ?? '';
    if (statusStr == '0') {
      statusStr = 'Un-Subscribed';
    } else if (statusStr == '1') {
      statusStr = 'Subscribed';
    }

    final rawReferralName = json['referral_name']?.toString().trim() ?? '';
    final createdByName = json['created_by_name']?.toString().trim() ?? '';
    final resolvedReferralName = rawReferralName.isNotEmpty
        ? (json['referral_name']?.toString() ?? '')
        : (createdByName.isNotEmpty ? createdByName : '');

    return Referral(
      id: json['id'] as int?,
      referralName: resolvedReferralName,
      referralEmail:
          (json['referral_email'] ?? json['email'])?.toString() ?? '',
      referredBy: (json['referred_by'] ?? json['created_by_name'])?.toString(),
      referredDate: (json['referred_date'] ?? json['created_at'])?.toString(),
      status: statusStr,
      subscribedDate: json['subscribed_date']?.toString(),
      referralLink: (json['referral_link'] ?? json['link_url'])?.toString(),
      fileName: json['file_name']?.toString(),
      fileUrl: json['file_url']?.toString(),
      createdByName: json['created_by_name']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'referral_name': referralName,
      'referral_email': referralEmail,
      'referred_by': referredBy,
      'referred_date': referredDate,
      'status': status,
      'subscribed_date': subscribedDate,
      'referral_link': referralLink,
      'file_name': fileName,
      'file_url': fileUrl,
      'created_by_name': createdByName,
    };
  }
}

class ReferralListData {
  final int currentPage;
  final List<Referral> data;
  final String? firstPageUrl;
  final int? from;
  final int lastPage;
  final String? lastPageUrl;
  final List<PaginationLink>? links;
  final String? nextPageUrl;
  final String? path;
  final int perPage;
  final String? prevPageUrl;
  final int? to;
  final int total;

  ReferralListData({
    required this.currentPage,
    required this.data,
    this.firstPageUrl,
    this.from,
    required this.lastPage,
    this.lastPageUrl,
    this.links,
    this.nextPageUrl,
    this.path,
    required this.perPage,
    this.prevPageUrl,
    this.to,
    required this.total,
  });

  factory ReferralListData.fromJson(Map<String, dynamic> json) {
    return ReferralListData(
      currentPage: json['current_page'] as int? ?? 1,
      data: (json['data'] as List<dynamic>? ?? [])
          .map((e) => Referral.fromJson(e as Map<String, dynamic>))
          .toList(),
      firstPageUrl: json['first_page_url']?.toString(),
      from: json['from'] as int?,
      lastPage: json['last_page'] as int? ?? 1,
      lastPageUrl: json['last_page_url']?.toString(),
      links: (json['links'] as List<dynamic>?)
          ?.map((e) => PaginationLink.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextPageUrl: json['next_page_url']?.toString(),
      path: json['path']?.toString(),
      perPage: json['per_page'] as int? ?? 10,
      prevPageUrl: json['prev_page_url']?.toString(),
      to: json['to'] as int?,
      total: json['total'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'current_page': currentPage,
      'data': data.map((e) => e.toJson()).toList(),
      'first_page_url': firstPageUrl,
      'from': from,
      'last_page': lastPage,
      'last_page_url': lastPageUrl,
      'links': links?.map((e) => e.toJson()).toList(),
      'next_page_url': nextPageUrl,
      'path': path,
      'per_page': perPage,
      'prev_page_url': prevPageUrl,
      'to': to,
      'total': total,
    };
  }
}

class PaginationLink {
  final String? url;
  final String? label;
  final bool active;

  PaginationLink({this.url, this.label, required this.active});

  factory PaginationLink.fromJson(Map<String, dynamic> json) {
    return PaginationLink(
      url: json['url']?.toString(),
      label: json['label']?.toString(),
      active: json['active'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {'url': url, 'label': label, 'active': active};
  }
}

// ==================== Customer Support ====================

class SupportTicket {
  final int? id;
  final String title;
  final String category;
  final String description;
  final String status;
  final String? ticketFrom;
  final String? date;
  final String? fileName;
  final String? fileUrl;
  final String? complaintAgainst;
  final String? againstId;
  final String? preferredResolution;
  final String? urgencyLevel;
  final int? userId;
  final String? complainantName;
  final String? complainantRole;
  final String? complaintDate;
  final String? evidenceFile;
  final String? dateResolved;
  final String? createdAt;
  final String? updatedAt;

  SupportTicket({
    this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.status,
    this.ticketFrom,
    this.date,
    this.fileName,
    this.fileUrl,
    this.complaintAgainst,
    this.againstId,
    this.preferredResolution,
    this.urgencyLevel,
    this.userId,
    this.complainantName,
    this.complainantRole,
    this.complaintDate,
    this.evidenceFile,
    this.dateResolved,
    this.createdAt,
    this.updatedAt,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> json) {
    String statusStr = json['status']?.toString() ?? 'Open';
    // Normalize status strings if needed

    return SupportTicket(
      id: json['id'] as int?,
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      description: (json['description'] ?? json['message'])?.toString() ?? '',
      status: statusStr,
      ticketFrom:
          (json['ticket_from'] ??
                  json['created_by_name'] ??
                  json['complaint_from'] ??
                  json['complainant_name'])
              ?.toString(),
      date: (json['date'] ?? json['created_at'] ?? json['complaint_date'])
          ?.toString(),
      fileName: (json['file_name'] ?? json['evidence_file'])?.toString(),
      fileUrl: (json['file_url'] ?? json['evidence_file'])?.toString(),
      complaintAgainst: json['complaint_against']?.toString(),
      againstId: json['against_id']?.toString(),
      preferredResolution: json['preferred_resolution']?.toString(),
      urgencyLevel: json['urgency_level']?.toString(),
      userId: json['user_id'] as int?,
      complainantName: json['complainant_name']?.toString(),
      complainantRole: json['complainant_role']?.toString(),
      complaintDate: json['complaint_date']?.toString(),
      evidenceFile: json['evidence_file']?.toString(),
      dateResolved: json['date_resolved']?.toString(),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'description': description,
      'status': status,
      'ticket_from': ticketFrom,
      'created_at': date,
      'file_name': fileName,
      'file_url': fileUrl,
      'complaint_against': complaintAgainst,
      'against_id': againstId,
      'preferred_resolution': preferredResolution,
      'urgency_level': urgencyLevel,
      'user_id': userId,
      'complainant_name': complainantName,
      'complainant_role': complainantRole,
      'complaint_date': complaintDate,
      'evidence_file': evidenceFile,
      'date_resolved': dateResolved,
      'updated_at': updatedAt,
    };
  }

  SupportTicket copyWith({
    int? id,
    String? title,
    String? category,
    String? description,
    String? status,
    String? ticketFrom,
    String? date,
    String? fileName,
    String? fileUrl,
    String? complaintAgainst,
    String? againstId,
    String? preferredResolution,
    String? urgencyLevel,
    int? userId,
    String? complainantName,
    String? complainantRole,
    String? complaintDate,
    String? evidenceFile,
    String? dateResolved,
    String? createdAt,
    String? updatedAt,
  }) {
    return SupportTicket(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      status: status ?? this.status,
      ticketFrom: ticketFrom ?? this.ticketFrom,
      date: date ?? this.date,
      fileName: fileName ?? this.fileName,
      fileUrl: fileUrl ?? this.fileUrl,
      complaintAgainst: complaintAgainst ?? this.complaintAgainst,
      againstId: againstId ?? this.againstId,
      preferredResolution: preferredResolution ?? this.preferredResolution,
      urgencyLevel: urgencyLevel ?? this.urgencyLevel,
      userId: userId ?? this.userId,
      complainantName: complainantName ?? this.complainantName,
      complainantRole: complainantRole ?? this.complainantRole,
      complaintDate: complaintDate ?? this.complaintDate,
      evidenceFile: evidenceFile ?? this.evidenceFile,
      dateResolved: dateResolved ?? this.dateResolved,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SupportTicketListData {
  final int currentPage;
  final List<SupportTicket> data;
  final String? firstPageUrl;
  final int? from;
  final int lastPage;
  final String? lastPageUrl;
  final List<PaginationLink>? links;
  final String? nextPageUrl;
  final String? path;
  final int perPage;
  final String? prevPageUrl;
  final int? to;
  final int total;

  SupportTicketListData({
    required this.currentPage,
    required this.data,
    this.firstPageUrl,
    this.from,
    required this.lastPage,
    this.lastPageUrl,
    this.links,
    this.nextPageUrl,
    this.path,
    required this.perPage,
    this.prevPageUrl,
    this.to,
    required this.total,
  });

  factory SupportTicketListData.fromJson(Map<String, dynamic> json) {
    return SupportTicketListData(
      currentPage: json['current_page'] as int? ?? 1,
      data: (json['data'] as List<dynamic>? ?? [])
          .map((e) => SupportTicket.fromJson(e as Map<String, dynamic>))
          .toList(),
      firstPageUrl: json['first_page_url']?.toString(),
      from: json['from'] as int?,
      lastPage: json['last_page'] as int? ?? 1,
      lastPageUrl: json['last_page_url']?.toString(),
      links: (json['links'] as List<dynamic>?)
          ?.map((e) => PaginationLink.fromJson(e as Map<String, dynamic>))
          .toList(),
      nextPageUrl: json['next_page_url']?.toString(),
      path: json['path']?.toString(),
      perPage: json['per_page'] as int? ?? 10,
      prevPageUrl: json['prev_page_url']?.toString(),
      to: json['to'] as int?,
      total: json['total'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'current_page': currentPage,
      'data': data.map((e) => e.toJson()).toList(),
      'first_page_url': firstPageUrl,
      'from': from,
      'last_page': lastPage,
      'last_page_url': lastPageUrl,
      'links': links?.map((e) => e.toJson()).toList(),
      'next_page_url': nextPageUrl,
      'path': path,
      'per_page': perPage,
      'prev_page_url': prevPageUrl,
      'to': to,
      'total': total,
    };
  }
}

class ConversationMessage {
  final int id;
  final int conversationId;
  final int senderId;
  final String senderType;
  final String message;
  final String? attachment;
  final int isRead;
  final String createdAt;
  final String updatedAt;
  final String? firstName;
  final String? lastName;

  ConversationMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderType,
    required this.message,
    this.attachment,
    required this.isRead,
    required this.createdAt,
    required this.updatedAt,
    this.firstName,
    this.lastName,
  });

  factory ConversationMessage.fromJson(Map<String, dynamic> json) {
    return ConversationMessage(
      id: json['id'] as int? ?? 0,
      conversationId: json['conversation_id'] as int? ?? 0,
      senderId: json['sender_id'] as int? ?? 0,
      senderType: json['sender_type']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      attachment: json['attachment']?.toString(),
      isRead: json['is_read'] as int? ?? 0,
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
      firstName: (json['firstname'] ?? json['first_name'])?.toString(),
      lastName: (json['lastname'] ?? json['last_name'])?.toString(),
    );
  }
}

class ConversationDetail {
  final int id;
  final int complaintId;
  final int complainantId;
  final int? adminId;
  final String? subject;
  final String status;
  final String createdAt;
  final String updatedAt;
  final String? complaintTitle;
  final int? raiserId;
  final int? subjectId;

  ConversationDetail({
    required this.id,
    required this.complaintId,
    required this.complainantId,
    this.adminId,
    this.subject,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.complaintTitle,
    this.raiserId,
    this.subjectId,
  });

  factory ConversationDetail.fromJson(Map<String, dynamic> json) {
    return ConversationDetail(
      id: json['id'] as int? ?? 0,
      complaintId: json['complaint_id'] as int? ?? 0,
      complainantId: json['complainant_id'] as int? ?? 0,
      adminId: json['admin_id'] as int?,
      subject: json['subject']?.toString(),
      status: json['status']?.toString() ?? 'open',
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
      complaintTitle: json['complaint_title']?.toString(),
      raiserId: json['raiser_id'] as int?,
      subjectId: json['subject_id'] as int?,
    );
  }
}

class ConversationResponse {
  final bool success;
  final ConversationDetail? conversation;
  final List<ConversationMessage> messages;

  ConversationResponse({
    required this.success,
    this.conversation,
    required this.messages,
  });

  factory ConversationResponse.fromJson(Map<String, dynamic> json) {
    final messagesRaw = json['messages'] as List?;
    final messagesList = messagesRaw != null
        ? messagesRaw
              .map(
                (e) => ConversationMessage.fromJson(e as Map<String, dynamic>),
              )
              .toList()
        : <ConversationMessage>[];

    return ConversationResponse(
      success: json['success'] as bool? ?? false,
      conversation: json['conversation'] != null
          ? ConversationDetail.fromJson(
              json['conversation'] as Map<String, dynamic>,
            )
          : null,
      messages: messagesList,
    );
  }
}

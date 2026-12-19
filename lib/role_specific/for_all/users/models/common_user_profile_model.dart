import 'package:smart_sports/common/models/api_models.dart';

class CommonUserProfileModel {
  final String? firstname;
  final String? lastname;
  final String? role;
  final String? loginEmail;
  final String? addressLine1;
  final String? addressLine2;
  final String? addressLine3;
  final String? city;
  final String? state;
  final String? zipCode;
  final String? country;
  final String? companyName;
  final String? designation;
  final String? department;
  final String? companyLogo;
  final String? companyLogoUrl;
  final String? officePhoneExt;
  final String? officePhone;
  final String? mobilePhoneExt;
  final String? mobilePhone;
  final String? faxCodeExt;
  final String? faxNumber;
  final String? companyWebsite;
  final String? timeZone;
  final List<String> sportsNames;
  final String? defaultDateFormat;
  final String? employerName;
  final int? isEmployerSupportHealthBenefits;
  final int? employerId;
  final String? hrFirstname;
  final String? hrLastname;
  final String? hrEmailid;
  final List<PreferClubItem> preferClubs;
  final List<PracticePlanItem> practicePlans;

  CommonUserProfileModel({
    this.firstname,
    this.lastname,
    this.role,
    this.loginEmail,
    this.addressLine1,
    this.addressLine2,
    this.addressLine3,
    this.city,
    this.state,
    this.zipCode,
    this.country,
    this.companyName,
    this.designation,
    this.department,
    this.companyLogo,
    this.companyLogoUrl,
    this.officePhoneExt,
    this.officePhone,
    this.mobilePhoneExt,
    this.mobilePhone,
    this.faxCodeExt,
    this.faxNumber,
    this.companyWebsite,
    this.timeZone,
    this.sportsNames = const [],
    this.defaultDateFormat,
    this.employerName,
    this.isEmployerSupportHealthBenefits,
    this.employerId,
    this.hrFirstname,
    this.hrLastname,
    this.hrEmailid,
    this.preferClubs = const [],
    this.practicePlans = const [],
  });

  factory CommonUserProfileModel.fromJson(Map<String, dynamic> json) {
    return CommonUserProfileModel(
      firstname: json['firstname']?.toString(),
      lastname: json['lastname']?.toString(),
      role: json['role']?.toString() ?? json['user_role']?.toString() ?? json['rolename']?.toString(),
      loginEmail: json['login_email']?.toString() ?? json['email']?.toString(),
      addressLine1: json['address_line_1']?.toString(),
      addressLine2: json['address_line_2']?.toString(),
      addressLine3: json['address_line_3']?.toString(),
      city: json['city']?.toString(),
      state: json['state']?.toString(),
      zipCode: json['zip_code']?.toString(),
      country: json['country']?.toString(),
      companyName: json['company_name']?.toString(),
      designation: json['designation']?.toString(),
      department: json['department']?.toString(),
      companyLogo: json['company_logo']?.toString(),
      companyLogoUrl: json['company_logo_url']?.toString(),
      officePhoneExt: json['office_phone_ext']?.toString(),
      officePhone: json['office_phone']?.toString(),
      mobilePhoneExt: json['mobile_phone_ext']?.toString(),
      mobilePhone: json['mobile_phone']?.toString(),
      faxCodeExt: json['fax_code_ext']?.toString(),
      faxNumber: json['fax_number']?.toString(),
      companyWebsite: json['company_website']?.toString(),
      timeZone: json['time_zone']?.toString(),
      sportsNames: (json['sports_names'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      defaultDateFormat: json['default_date_format']?.toString(),
      employerName: json['employer_name']?.toString(),
      isEmployerSupportHealthBenefits: json['is_employer_support_health_benefits'] is int
          ? json['is_employer_support_health_benefits'] as int
          : int.tryParse(json['is_employer_support_health_benefits']?.toString() ?? ''),
      employerId: json['employer_id'] is int
          ? json['employer_id'] as int
          : int.tryParse(json['employer_id']?.toString() ?? ''),
      hrFirstname: json['hr_firstname']?.toString(),
      hrLastname: json['hr_lastname']?.toString(),
      hrEmailid: json['hr_emailid']?.toString(),
      preferClubs: (json['prefer_clubs'] is List)
          ? (json['prefer_clubs'] as List)
              .map((e) => PreferClubItem.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList()
          : (json['preferred_clubs'] is List)
              ? (json['preferred_clubs'] as List)
                  .map((e) => PreferClubItem.fromJson(Map<String, dynamic>.from(e as Map)))
                  .toList()
              : const [],
      practicePlans: (json['practice_plans'] is List)
          ? (json['practice_plans'] as List)
              .map((e) => PracticePlanItem.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList()
          : const [],
    );
  }
}

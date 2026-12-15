import 'package:smart_sports/common/models/api_models.dart';

/// Shared helpers for populating profile form fields from [UserProfile] (GET user-profile API).
/// Each role's profile page applies only the keys it has controllers for.
class ProfileFormInitializer {
  ProfileFormInitializer._();

  /// Keys used by profile forms. Match API/doc and [UserProfile] fields.
  static const String keyFirstname = 'firstname';
  static const String keyLastname = 'lastname';
  static const String keyEmail = 'email';
  static const String keyAddressLine1 = 'address_line_1';
  static const String keyAddressLine2 = 'address_line_2';
  static const String keyAddressLine3 = 'address_line_3';
  static const String keyCity = 'city';
  static const String keyState = 'state';
  static const String keyZipCode = 'zip_code';
  static const String keyCountry = 'country';
  static const String keyPhone = 'phone';
  static const String keySportsNames = 'sports_names';
  static const String keyCompanyName = 'company_name';
  static const String keyDesignation = 'designation';
  static const String keyDepartment = 'department';
  static const String keyOfficePhone = 'office_phone';
  static const String keyOfficePhoneExt = 'office_phone_ext';
  static const String keyMobilePhone = 'mobile_phone';
  static const String keyMobilePhoneExt = 'mobile_phone_ext';
  static const String keyFaxNumber = 'fax_number';
  static const String keyFaxCodeExt = 'fax_code_ext';
  static const String keyCompanyWebsite = 'company_website';
  static const String keyEmployerName = 'employer_name';
  static const String keyHrFirstname = 'hr_firstname';
  static const String keyHrLastname = 'hr_lastname';
  static const String keyHrEmailid = 'hr_emailid';
  static const String keyDefaultDateFormat = 'default_date_format';

  /// Builds a map of form field keys to display values from [user].
  /// Returns empty map if [user] is null. Each profile page uses only the keys it needs.
  static Map<String, String> toFormMap(UserProfile? user) {
    if (user == null) return {};
    final parts = user.name.split(' ');
    final first = user.firstname ?? (parts.isNotEmpty ? parts.first : '');
    final last = user.lastname ?? (parts.length > 1 ? parts.sublist(1).join(' ') : '');
    return {
      keyFirstname: first,
      keyLastname: last,
      keyEmail: user.email,
      keyAddressLine1: user.addressLine1 ?? '',
      keyAddressLine2: user.addressLine2 ?? '',
      keyAddressLine3: user.addressLine3 ?? '',
      keyCity: user.city ?? '',
      keyState: user.state ?? '',
      keyZipCode: user.zipCode ?? '',
      keyCountry: user.country ?? '',
      keyPhone: user.phone ?? user.mobilePhone ?? '',
      keySportsNames: (user.sportsNames ?? []).join(', '),
      keyCompanyName: user.companyName ?? '',
      keyDesignation: user.designation ?? '',
      keyDepartment: user.department ?? '',
      keyOfficePhone: user.officePhone ?? '',
      keyOfficePhoneExt: user.officePhoneExt ?? '',
      keyMobilePhone: user.mobilePhone ?? '',
      keyMobilePhoneExt: user.mobilePhoneExt ?? '',
      keyFaxNumber: user.faxNumber ?? '',
      keyFaxCodeExt: user.faxCodeExt ?? '',
      keyCompanyWebsite: user.companyWebsite ?? '',
      keyEmployerName: user.employerName ?? '',
      keyHrFirstname: user.hrFirstname ?? '',
      keyHrLastname: user.hrLastname ?? '',
      keyHrEmailid: user.hrEmailid ?? '',
      keyDefaultDateFormat: user.defaultDateFormat ?? '',
    };
  }
}

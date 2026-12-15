import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/storage_service.dart';
import '../providers/auth_provider.dart';

/// Helper to persist and retrieve sign-up address and contact details
/// across all registration forms.
class SignupDetailsHelper {
  static const String keyAddress1 = 'signup_address_line1';
  static const String keyAddress2 = 'signup_address_line2';
  static const String keyCity = 'signup_city';
  static const String keyState = 'signup_state';
  static const String keyZip = 'signup_zip_code';
  static const String keyCountry = 'signup_country';
  static const String keyTimeZone = 'signup_time_zone';
  static const String keyOfficePhoneExt = 'signup_office_phone_ext';
  static const String keyOfficePhone = 'signup_office_phone';
  static const String keyMobilePhoneExt = 'signup_mobile_phone_ext';
  static const String keyMobilePhone = 'signup_mobile_phone';
  static const String keyCompanyWebsite = 'signup_company_website';
  static const String keyDateFormat = 'signup_default_date_format';

  /// Saves signup details into local storage for persistent pre-fill
  static Future<void> saveSignupDetails({
    String? addressLine1,
    String? addressLine2,
    String? city,
    String? state,
    String? zipCode,
    String? country,
    String? timeZone,
    String? officePhoneExt,
    String? officePhone,
    String? mobilePhoneExt,
    String? mobilePhone,
    String? companyWebsite,
    String? defaultDateFormat,
  }) async {
    final storage = StorageService();
    if (addressLine1 != null && addressLine1.trim().isNotEmpty) {
      await storage.saveString(keyAddress1, addressLine1.trim());
    }
    if (addressLine2 != null && addressLine2.trim().isNotEmpty) {
      await storage.saveString(keyAddress2, addressLine2.trim());
    }
    if (city != null && city.trim().isNotEmpty) {
      await storage.saveString(keyCity, city.trim());
    }
    if (state != null && state.trim().isNotEmpty) {
      await storage.saveString(keyState, state.trim());
    }
    if (zipCode != null && zipCode.trim().isNotEmpty) {
      await storage.saveString(keyZip, zipCode.trim());
    }
    if (country != null && country.trim().isNotEmpty) {
      await storage.saveString(keyCountry, country.trim());
    }
    if (timeZone != null && timeZone.trim().isNotEmpty) {
      await storage.saveString(keyTimeZone, timeZone.trim());
    }
    if (officePhoneExt != null && officePhoneExt.trim().isNotEmpty) {
      await storage.saveString(keyOfficePhoneExt, officePhoneExt.trim());
    }
    if (officePhone != null && officePhone.trim().isNotEmpty) {
      await storage.saveString(keyOfficePhone, officePhone.trim());
    }
    if (mobilePhoneExt != null && mobilePhoneExt.trim().isNotEmpty) {
      await storage.saveString(keyMobilePhoneExt, mobilePhoneExt.trim());
    }
    if (mobilePhone != null && mobilePhone.trim().isNotEmpty) {
      await storage.saveString(keyMobilePhone, mobilePhone.trim());
    }
    if (companyWebsite != null && companyWebsite.trim().isNotEmpty) {
      await storage.saveString(keyCompanyWebsite, companyWebsite.trim());
    }
    if (defaultDateFormat != null && defaultDateFormat.trim().isNotEmpty) {
      await storage.saveString(keyDateFormat, defaultDateFormat.trim());
    }
  }

  /// Retrieves address details combining UserProfile and local storage
  static Future<Map<String, String>> getSignupAddress([WidgetRef? ref]) async {
    final user = ref?.read(currentUserProvider) ?? ref?.read(authStateProvider).user;
    final storage = StorageService();

    final address1 = (user?.addressLine1?.isNotEmpty == true
            ? user!.addressLine1!
            : await storage.getString(keyAddress1)) ??
        '';
    final address2 = (user?.addressLine2?.isNotEmpty == true
            ? user!.addressLine2!
            : await storage.getString(keyAddress2)) ??
        '';
    final city = (user?.city?.isNotEmpty == true
            ? user!.city!
            : await storage.getString(keyCity)) ??
        '';
    final state = (user?.state?.isNotEmpty == true
            ? user!.state!
            : await storage.getString(keyState)) ??
        '';
    final zip = (user?.zipCode?.isNotEmpty == true
            ? user!.zipCode!
            : await storage.getString(keyZip)) ??
        '';
    final country = (user?.country?.isNotEmpty == true
            ? user!.country!
            : await storage.getString(keyCountry)) ??
        '';
    final timeZone = (user?.timeZone?.isNotEmpty == true
            ? user!.timeZone!
            : await storage.getString(keyTimeZone)) ??
        '';

    return {
      'addressLine1': address1,
      'addressLine2': address2,
      'city': city,
      'state': state,
      'zipCode': zip,
      'country': country,
      'timeZone': timeZone,
    };
  }

  /// Retrieves contact details combining UserProfile and local storage
  static Future<Map<String, String>> getSignupContact([WidgetRef? ref]) async {
    final user = ref?.read(currentUserProvider) ?? ref?.read(authStateProvider).user;
    final storage = StorageService();

    final officeExt = (user?.officePhoneExt?.isNotEmpty == true
            ? user!.officePhoneExt!
            : await storage.getString(keyOfficePhoneExt)) ??
        '';
    final officePhone = (user?.officePhone?.isNotEmpty == true
            ? user!.officePhone!
            : await storage.getString(keyOfficePhone)) ??
        '';
    final mobileExt = (user?.mobilePhoneExt?.isNotEmpty == true
            ? user!.mobilePhoneExt!
            : await storage.getString(keyMobilePhoneExt)) ??
        '';
    final mobilePhone = (user?.mobilePhone?.isNotEmpty == true
            ? user!.mobilePhone!
            : await storage.getString(keyMobilePhone)) ??
        '';
    final website = (user?.companyWebsite?.isNotEmpty == true
            ? user!.companyWebsite!
            : await storage.getString(keyCompanyWebsite)) ??
        '';
    final dateFormat = (user?.defaultDateFormat?.isNotEmpty == true
            ? user!.defaultDateFormat!
            : await storage.getString(keyDateFormat)) ??
        '';
    final designation = user?.designation ?? '';
    final department = user?.department ?? '';

    return {
      'officePhoneExt': officeExt,
      'officePhone': officePhone,
      'mobilePhoneExt': mobileExt,
      'mobilePhone': mobilePhone,
      'companyWebsite': website,
      'defaultDateFormat': dateFormat,
      'designation': designation,
      'department': department,
    };
  }
}

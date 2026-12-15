// validators.dart
import 'package:email_validator/email_validator.dart';

class Validators {
  static String? required(String? v, {String field = 'This field'}) {
    if (v == null || v.trim().isEmpty) return 'Please enter $field';
    return null;
  }

  static String? addressLine(String? v, {String field = 'Address line 1'}) {
    if (v == null || v.trim().isEmpty) return 'Please enter $field';
    if (RegExp(r'^\d+$').hasMatch(v.trim())) {
      return 'Please enter valid $field';
    }
    return null;
  }

  static String? email(String? v) {
    final trimmed = (v ?? '').trim();
    if (trimmed.isEmpty) return 'Please enter Email Address';
    if (!EmailValidator.validate(trimmed)) return 'Please enter valid Email Address';
    return null;
  }

  static String? password(String? v) {
    final trimmed = (v ?? '').trim();
    if (trimmed.isEmpty) return 'Please enter Password';
    if (trimmed.length < 8) return 'Please enter valid Password (min 8 characters)';
    return null;
  }

  static String? confirmPassword(String? v, String? other) {
    final trimmed = (v ?? '').trim();
    if (trimmed.isEmpty) return 'Please enter Confirm Password';
    if (trimmed != (other ?? '').trim()) {
      return 'Please enter valid Confirm Password (passwords do not match)';
    }
    return null;
  }

  static String _extractPhoneCodeDigits(String? countryCode) {
    if (countryCode == null) return '';
    final trimmed = countryCode.trim();
    if (trimmed.isEmpty) return '';
    
    // Split by underscore if it's in the id_code/id_phonecode format
    final parts = trimmed.split('_');
    final rawCode = parts.length >= 2 ? parts[1] : trimmed;
    
    // Extract only digits
    return rawCode.replaceAll(RegExp(r'\D'), '');
  }

  static String? zipCode(String? v, {bool isRequired = true, String field = 'Zip Code'}) {
    if (v == null || v.trim().isEmpty) {
      if (isRequired) return 'Please enter $field';
      return null;
    }
    final trimmed = v.trim();
    if (RegExp(r'^0+$').hasMatch(trimmed)) {
      return 'Please enter valid $field';
    }
    if (trimmed.length < 3 || trimmed.length > 10) {
      return 'Please enter valid $field';
    }
    return null;
  }

  static String? phone(String? v, {String? countryCode, String field = 'Phone number'}) {
    if (v == null || v.trim().isEmpty) {
      return null; // Optional, or handled by requiredPhone() if needed
    }
    final trimmed = v.trim();
    
    // Ensure the national number contains only digits
    if (RegExp(r'[^\d]').hasMatch(trimmed)) {
      return 'Please enter valid $field';
    }

    // Check if phone number is all zeros (e.g. 00000000)
    if (RegExp(r'^0+$').hasMatch(trimmed)) {
      return 'Please enter valid $field';
    }
    
    if (trimmed.length < 7) {
      return 'Please enter valid $field (min 7 digits)';
    }
    if (trimmed.length > 12) {
      return 'Please enter valid $field (max 12 digits)';
    }
    
    if (countryCode != null && countryCode.trim().isNotEmpty) {
      final ccDigits = _extractPhoneCodeDigits(countryCode);
      if (ccDigits.isNotEmpty) {
        final totalLength = ccDigits.length + trimmed.length;
        if (totalLength > 15) {
          return 'Please enter valid $field (too long)';
        }
      }
    }
    return null;
  }

  /// Phone required + format. Use when field is mandatory.
  static String? requiredPhone(String? v, {String field = 'Phone number', String? countryCode}) {
    final requiredErr = required(v, field: field);
    if (requiredErr != null) return requiredErr;
    return phone(v, countryCode: countryCode, field: field);
  }

  /// Prepends https:// if no scheme is present. Returns null if empty.
  /// Use this before submitting a URL to the API.
  static String? normalizeUrl(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final trimmed = v.trim();
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return 'https://$trimmed';
    }
    return trimmed;
  }

  /// Optional URL format. Returns null if empty; validates format if not empty.
  /// Accepts with or without scheme (e.g. google.com or https://google.com).
  static String? url(String? v, {String field = 'Website'}) {
    if (v == null || v.trim().isEmpty) return null;
    final trimmed = v.trim();

    // Strip scheme and www. then verify a real domain.tld structure remains.
    var host = trimmed;
    if (host.startsWith('https://')) {
      host = host.substring(8);
    } else if (host.startsWith('http://')) {
      host = host.substring(7);
    }
    if (host.startsWith('www.')) { host = host.substring(4); }
    final slashIdx = host.indexOf('/');
    if (slashIdx >= 0) host = host.substring(0, slashIdx);
    if (!host.contains('.')) {
      return 'Please enter a valid website (e.g. google.com)';
    }

    final urlPattern = RegExp(
      r'^(https?:\/\/)?([\w\-]+\.)+[a-zA-Z]{2,}(:\d+)?(\/[^\s]*)?$',
      caseSensitive: false,
    );
    if (!urlPattern.hasMatch(trimmed)) {
      return 'Please enter a valid website (e.g. google.com)';
    }
    return null;
  }
}

class RegistrationConstants {
  static const String KEY_REGISTRATION_STEP = 'registration_step';
  static const String KEY_TEMP_ROLE = 'temp_selected_role';

  // Local step tracking (used when API does not return current_step in getProfile)
  static const String KEY_LOCAL_REGISTRATION_STEP = 'local_registration_step';

  /// Persisted after Free or Paid membership is chosen + confirmed.
  /// This is the primary local signal that a user has fully completed
  /// registration, used when the API does NOT return `subscription_type`
  /// or `current_step` (staging environment limitation).
  static const String KEY_REGISTRATION_COMPLETE = 'registration_complete';

  // Steps
  static const String STEP_EMAIL_VERIFIED = 'email_verified';
  static const String STEP_ROLE_SELECTED = 'role_selected';
  static const String STEP_COMPLETED = 'completed';
  // Member Registration Draft Keys
  static const String KEY_MEMBER_PRACTICE_DAYS = 'member_practice_days';
  static const String KEY_MEMBER_PRACTICE_START_TIME =
      'member_practice_start_time';
  static const String KEY_MEMBER_PRACTICE_END_TIME = 'member_practice_end_time';
  static const String KEY_MEMBER_SELECTED_CLUBS = 'member_selected_clubs';
  static const String KEY_MEMBER_DISTANCE = 'member_distance';
  static const String KEY_MEMBER_DISTANCE_UNIT = 'member_distance_unit';
  static const String KEY_MEMBER_EMPLOYER_HEALTH_BENEFITS =
      'member_employer_health_benefits';
  static const String KEY_MEMBER_EMPLOYER_NAME = 'member_employer_name';
  static const String KEY_MEMBER_HR_FIRST_NAME = 'member_hr_first_name';
  static const String KEY_MEMBER_HR_LAST_NAME = 'member_hr_last_name';
  static const String KEY_MEMBER_HR_EMAIL = 'member_hr_email';
  static const String KEY_MEMBER_DESIGNATION = 'member_designation';
  static const String KEY_MEMBER_DEPARTMENT = 'member_department';
  static const String KEY_MEMBER_OFFICE_NUMBER = 'member_office_number';
  static const String KEY_MEMBER_MOBILE_NUMBER = 'member_mobile_number';
  static const String KEY_MEMBER_COMPANY_WEBSITE = 'member_company_website';
  static const String KEY_MEMBER_DATE_FORMAT = 'member_date_format';
  static const String KEY_MEMBER_OFFICE_COUNTRY_CODE =
      'member_office_country_code';
  static const String KEY_MEMBER_MOBILE_COUNTRY_CODE =
      'member_mobile_country_code';

  static const Map<String, String> countryToTimeZone = {
    'India': 'Asia/Calcutta',
    'United States': 'America/New_York',
    'United Kingdom': 'Europe/London',
    'USA': 'America/New_York',
    'UK': 'Europe/London',
    'Australia': 'Australia/Sydney',
    'Canada': 'America/Toronto',
    'Germany': 'Europe/Berlin',
    'France': 'Europe/Paris',
    'Japan': 'Asia/Tokyo',
    'China': 'Asia/Shanghai',
    'Brazil': 'America/Sao_Paulo',
    'Mexico': 'America/Mexico_City',
    'Spain': 'Europe/Madrid',
    'Italy': 'Europe/Rome',
    'Netherlands': 'Europe/Amsterdam',
    'Singapore': 'Asia/Singapore',
    'UAE': 'Asia/Dubai',
    'United Arab Emirates': 'Asia/Dubai',
    'Saudi Arabia': 'Asia/Riyadh',
    'South Africa': 'Africa/Johannesburg',
    'Indonesia': 'Asia/Jakarta',
    'Thailand': 'Asia/Bangkok',
    'Vietnam': 'Asia/Ho_Chi_Minh',
    'Malaysia': 'Asia/Kuala_Lumpur',
    'Philippines': 'Asia/Manila',
    'Pakistan': 'Asia/Karachi',
    'Bangladesh': 'Asia/Dhaka',
    'Egypt': 'Africa/Cairo',
    'Nigeria': 'Africa/Lagos',
    'Kenya': 'Africa/Nairobi',
    'Russia': 'Europe/Moscow',
    'Turkey': 'Europe/Istanbul',
    'Poland': 'Europe/Warsaw',
    'South Korea': 'Asia/Seoul',
    'Hong Kong': 'Asia/Hong_Kong',
    'Israel': 'Asia/Jerusalem',
    'Iran': 'Asia/Tehran',
    'Iraq': 'Asia/Baghdad',
    'Afghanistan': 'Asia/Kabul',
    'Sri Lanka': 'Asia/Colombo',
    'Nepal': 'Asia/Katmandu',
    'Myanmar': 'Asia/Rangoon',
    'New Zealand': 'Pacific/Auckland',
    'Argentina': 'America/Argentina/Buenos_Aires',
    'Chile': 'America/Santiago',
    'Colombia': 'America/Bogota',
    'Mumbai': 'Asia/Calcutta',
    'Maharashtra': 'Asia/Calcutta',
  };
}

enum Environment { dev, staging, prod }

class AppConfig {
  static Environment environment = Environment.staging;

  static void setEnvironment(Environment env) {
    environment = env;
  }

  static String get environmentName {
    switch (environment) {
      case Environment.dev:
        return 'development';
      case Environment.staging:
        return 'staging';
      case Environment.prod:
        return 'production';
    }
  }

  static String get appName {
    switch (environment) {
      case Environment.dev:
        return 'USC Dev';
      case Environment.staging:
        return 'USC Staging';
      case Environment.prod:
        return 'Universal Sport Connect';
    }
  }

  /// Deep link custom scheme for the active flavor (uscdev, uscstaging, usc)
  static String get deepLinkScheme {
    switch (environment) {
      case Environment.dev:
        return 'uscdev';
      case Environment.staging:
        return 'uscstaging';
      case Environment.prod:
        return 'usc';
    }
  }

  /// Deep link web host for the active flavor
  static String get deepLinkHost {
    switch (environment) {
      case Environment.dev:
        return 'stg-sports-admin.sekai-ichi.com';
      case Environment.staging:
        return 'stg-sports-admin.sekai-ichi.com';
      case Environment.prod:
        return 'usportconnect.com';
    }
  }

  /// Base URL for shareable links (https://...) based on the active flavor
  static String get webShareBaseUrl {
    return 'https://$deepLinkHost';
  }

  /// Generates a shareable club deep link based on active flavor
  /// e.g. https://stg-sports-admin.sekai-ichi.com/club/12
  static String getClubShareUrl(int clubId) {
    return '$webShareBaseUrl/club/$clubId';
  }

  /// Generates the courts shareable link based on active flavor
  /// e.g. https://stg-sports-admin.sekai-ichi.com/courts
  static String get courtsShareUrl {
    return '$webShareBaseUrl/courts';
  }

  /// Generic helper to get share URL for any resource based on the active flavor
  /// e.g. getShareUrl('club', 12) -> https://.../club/12
  /// e.g. getShareUrl('booking', 5) -> https://.../booking/5
  static String getShareUrl(String resource, dynamic id) {
    return '$webShareBaseUrl/$resource/$id';
  }
}

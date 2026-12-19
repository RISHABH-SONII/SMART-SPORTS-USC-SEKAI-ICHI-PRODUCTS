/// API Configuration for Smart Sports App
/// This file contains environment-specific configurations
library;

import 'app_config.dart';

class ApiConfig {
  // Environment Configuration (dynamically retrieved from AppConfig)
  static String get environment => AppConfig.environmentName;

  // Base URLs for different environments
  static const Map<String, String> baseUrls = {
    'development': 'https://stg-sports-admin.sekai-ichi.com',
    'staging': 'https://stg-sports-admin.sekai-ichi.com',
    'production': 'https://usportconnect.com',
  };

  // Get current base URL
  static String get baseUrl => baseUrls[environment]!;

  // API version
  static const String apiVersion = 'api';

  // Full API base URL
  static String get apiBaseUrl => '$baseUrl/$apiVersion';

  // Authentication token (will be set dynamically)
  static String? authToken;

  // Default headers for API requests
  static Map<String, String> get headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    if (authToken != null) 'Authorization': 'Bearer $authToken',
  };

  // API Timeout settings
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Debug settings
  static const bool enableLogging = true;
  static const bool enableRequestLogging = true;

  // Stripe Configuration is now handled dynamically via PaymentSettingsService
}

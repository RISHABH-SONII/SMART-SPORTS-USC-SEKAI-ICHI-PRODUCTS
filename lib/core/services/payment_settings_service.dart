import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/common/models/api_response.dart';
import 'package:smart_sports/core/repository/site_settings_repository.dart';
import 'storage_service.dart';

final paymentSettingsServiceProvider =
    AsyncNotifierProvider<PaymentSettingsService, SiteSettingData?>(
      PaymentSettingsService.new,
    );

class PaymentSettingsService extends AsyncNotifier<SiteSettingData?> {
  final SiteSettingsRepository _repository = SiteSettingsRepository();
  final StorageService _storageService = StorageService();

  @override
  Future<SiteSettingData?> build() async {
    try {
      final cachedJson = await _storageService.getString('site_settings_cache');
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final decoded = jsonDecode(cachedJson);
        if (decoded is Map<String, dynamic>) {
          state = AsyncData(SiteSettingData.fromJson(decoded));
        }
      }
    } catch (_) {}
    return _fetchSettings();
  }

  Future<SiteSettingData?> _fetchSettings() async {
    try {
      final response = await _repository.fetchSiteSettings();
      var settings = response.data;

    // Check if authUser provides user/club-specific utilization colors or overrides
    if (response.authUser != null) {
      final auth = response.authUser!;
      final authBgBelow50 = auth['utilization_below_50_background_color'] as String?;
      final authTextBelow50 = auth['utilization_below_50_text_color'] as String?;
      final authBg50To75 = auth['utilization_50_to_75_background_color'] as String?;
      final authText50To75 = auth['utilization_50_to_75_text_color'] as String?;
      final authBgAbove75 = auth['utilization_above_75_background_color'] as String?;
      final authTextAbove75 = auth['utilization_above_75_text_color'] as String?;

      if (authBgBelow50 != null ||
          authTextBelow50 != null ||
          authBg50To75 != null ||
          authText50To75 != null ||
          authBgAbove75 != null ||
          authTextAbove75 != null) {
        settings = settings.copyWith(
          utilizationBelow50BackgroundColor:
              authBgBelow50 ?? settings.utilizationBelow50BackgroundColor,
          utilizationBelow50TextColor:
              authTextBelow50 ?? settings.utilizationBelow50TextColor,
          utilization50To75BackgroundColor:
              authBg50To75 ?? settings.utilization50To75BackgroundColor,
          utilization50To75TextColor:
              authText50To75 ?? settings.utilization50To75TextColor,
          utilizationAbove75BackgroundColor:
              authBgAbove75 ?? settings.utilizationAbove75BackgroundColor,
          utilizationAbove75TextColor:
              authTextAbove75 ?? settings.utilizationAbove75TextColor,
        );
      }
    }

    // Save to local cache
    try {
      await _storageService.saveString('site_settings_cache', jsonEncode(settings.toJson()));
    } catch (_) {}

    // Initialize Stripe
    if (settings.stripeApiKey != null && settings.stripeApiKey!.isNotEmpty) {
      Stripe.publishableKey = settings.stripeApiKey!;
      Stripe.merchantIdentifier = 'merchant.com.courtreserve.sekai_ichi';
      await Stripe.instance.applySettings();
    }

    return settings;
  } catch (e) {
    try {
      final cached = await _storageService.getString('site_settings_cache');
      if (cached != null && cached.isNotEmpty) {
        return SiteSettingData.fromJson(jsonDecode(cached));
      }
    } catch (_) {}
    rethrow;
  }
}

  // Getters for Payment Keys (accessed via ref.read(provider.notifier))
  // Only read state.value when hasValue to avoid LateInitializationError while loading
  SiteSettingData? get _data => state.hasValue ? state.value : null;

  String? get stripePublishableKey => _data?.stripeApiKey;
  String? get stripeSecretKey => _data?.stripeSecretKey;
  bool get isStripeEnabled => _data?.stripeIsEnabled == 1;

  String? get paypalClientId => _data?.paypalClientId;
  String? get paypalSecretKey => _data?.paypalSecretKey;
  bool get isPaypalEnabled => _data?.paypalIsEnabled == 1;
  String? get paypalUrl => _data?.paypalUrl;

  bool get isBankTransferEnabled => _data?.bankTransferIsEnabled == 1;
  String? get financialYearStart => _data?.financialYearStart;
  String? get financialYearEnd => _data?.financialYearEnd;

  // General Site Settings Getters
  String? get japanConsumptionTax => _data?.japanConsumptionTax;
  String? get japanTaxRegistrationNumber => _data?.japanTaxRegistrationNumber;
  String? get applicableCurrency => _data?.applicableCurrency;
  bool get isFeedbackReview => _data?.isFeedbackReview == 1;
  String? get referralsDiscountValidity => _data?.referralsDiscountValidity;
  String? get referralsRewards => _data?.referralsRewards;
  String? get subscriptionDiscount => _data?.subscriptionDiscount;
  String? get bookingCommission => _data?.bookingCommission;
  String? get freeTrialForPaidServices => _data?.freeTrialForPaidServices;

  // Utilization Colors Getters
  String? get utilizationBelow50BackgroundColor =>
      _data?.utilizationBelow50BackgroundColor;
  String? get utilizationBelow50TextColor =>
      _data?.utilizationBelow50TextColor;
  String? get utilization50To75BackgroundColor =>
      _data?.utilization50To75BackgroundColor;
  String? get utilization50To75TextColor =>
      _data?.utilization50To75TextColor;
  String? get utilizationAbove75BackgroundColor =>
      _data?.utilizationAbove75BackgroundColor;
  String? get utilizationAbove75TextColor =>
      _data?.utilizationAbove75TextColor;

  SiteSettingData? get settings => _data;

  /// Refetches site settings and updates the provider state
  Future<SiteSettingData?> refreshSettings() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchSettings());
    return state.value;
  }

  /// Updates site settings on backend and refreshes state, returning full API response
  Future<ApiResponse<Map<String, dynamic>>> updateSettings(
    Map<String, dynamic> data,
  ) async {
    final response = await _repository.updateSiteSettings(data);
    if (response.success) {
      await refreshSettings();
    }
    return response;
  }
}

/// Semantic alias for accessing site settings
final siteSettingsProvider = paymentSettingsServiceProvider;

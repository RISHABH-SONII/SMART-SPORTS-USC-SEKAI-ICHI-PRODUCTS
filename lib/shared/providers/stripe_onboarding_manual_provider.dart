import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/network/network_client.dart';
import '../models/stripe_onboarding_manual_model.dart';

final stripeOnboardingManualProvider =
    FutureProvider.autoDispose<StripeOnboardingManualModel?>((ref) async {
  final networkClient = NetworkClient();
  try {
    final response = await networkClient.get<dynamic>(
      ApiEndpoints.getStripeOnboardingManualUrl(),
    );

    if (response.success && response.data != null) {
      if (response.data is Map<String, dynamic>) {
        final responseData = response.data as Map<String, dynamic>;
        final dataToParse = responseData.containsKey('data')
            ? responseData['data']
            : responseData;

        if (dataToParse != null && dataToParse is Map<String, dynamic>) {
          return StripeOnboardingManualModel.fromJson(dataToParse);
        }
      }
    }
  } catch (e, stack) {
    debugPrint('⚠️ Error fetching stripe onboarding manual: $e');
    debugPrint('$stack');
    rethrow;
  }
  return null;
});


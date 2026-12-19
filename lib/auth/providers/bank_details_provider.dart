import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/common/models/api_models.dart';

import 'auth_provider.dart';

class BankDetailsCombinedData {
  final BankDetailsData bankDetails;
  final List<StripePaymentMethodItem> stripePaymentMethods;

  BankDetailsCombinedData({
    required this.bankDetails,
    this.stripePaymentMethods = const [],
  });
}

// Provider to fetch bank details (and stripe payment methods for corporate users)
final bankDetailsProvider =
    FutureProvider.autoDispose.family<BankDetailsCombinedData, bool>((ref, isCorporate) async {
  final authService = ref.watch(authServiceProvider);
  final currentUser = ref.watch(currentUserProvider);

  final userIsCorporate =
      isCorporate || (currentUser?.role?.toLowerCase().contains('corporate') ?? false);

  final bankDetailsFuture = authService.getBankDetails();
  final stripePaymentMethodsFuture = userIsCorporate
      ? authService.getStripePaymentMethods()
      : Future.value(<StripePaymentMethodItem>[]);

  final results = await Future.wait([
    bankDetailsFuture,
    stripePaymentMethodsFuture,
  ]);

  return BankDetailsCombinedData(
    bankDetails: results[0] as BankDetailsData,
    stripePaymentMethods: (results[1] as List).cast<StripePaymentMethodItem>(),
  );
});

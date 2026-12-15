import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';

/// Provider to fetch freelancer company details for Company Details tab
final companyDetailsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final authService = ref.watch(authServiceProvider);
  return await authService.getCompanyDetails();
});

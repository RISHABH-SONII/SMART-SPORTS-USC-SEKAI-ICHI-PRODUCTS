import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user_financial_model.dart';
import '../repository/user_financial_repository.dart';

final userFinancialRepositoryProvider = Provider<UserFinancialRepository>(
  (ref) => UserFinancialRepository(),
);

/// Fetches `/users-financial` summary metrics for the given date filter params.
final userFinancialProvider = FutureProvider.autoDispose
    .family<UserFinancialData, UserFinancialQueryParams>((ref, params) async {
  final repository = ref.read(userFinancialRepositoryProvider);
  return repository.getUserFinancial(params);
});

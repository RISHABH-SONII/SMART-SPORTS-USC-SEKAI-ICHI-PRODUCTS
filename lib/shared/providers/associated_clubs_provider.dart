import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';

/// Coach profile: fetch associated clubs + related data from `/api/profile/associated-clubs`.
final associatedClubsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final authService = ref.watch(authServiceProvider);
  return await authService.getAssociatedClubs();
});

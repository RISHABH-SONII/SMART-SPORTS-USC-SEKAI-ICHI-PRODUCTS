import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';

/// Provider to fetch Member role profile members.
final profileMembersProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final authService = ref.watch(authServiceProvider);
  return await authService.getProfileMembers();
});

/// Provider to fetch Member role profile members by userId.
final profileMembersByIdProvider = FutureProvider.family.autoDispose<Map<String, dynamic>, int>((
  ref,
  userId,
) async {
  final authService = ref.watch(authServiceProvider);
  return await authService.getProfileMembersById(userId);
});

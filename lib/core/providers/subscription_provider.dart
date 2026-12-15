import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/common/models/api_models.dart';

import '../constants/api_endpoints.dart';
import '../models/free_membership_plan_model.dart';
import '../network/network_client.dart';
import '../services/storage_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/repository/auth_repository.dart';

// Provider to fetch subscriptions from /api/profile/subscriptions
// Watches auth state so logout / user switch automatically clears & refetches.
final subscriptionsProvider = FutureProvider<ProfileSubscriptionData>((
  ref,
) async {
  final auth = ref.watch(
    authStateProvider.select((s) => (isAuth: s.isAuthenticated, userId: s.user?.id)),
  );
  if (!auth.isAuth || auth.userId == null) {
    return ProfileSubscriptionData();
  }
  final authService = ref.watch(authServiceProvider);
  return await authService.getSubscriptions();
});

/// Checks if the logged in user has approved access to Coach Ratings & Reviews
/// Strictly checks /api/profile/subscriptions (subscriptionsProvider).
final coachRatingsAccessProvider = Provider.autoDispose<bool>((ref) {
  final isAuth = ref.watch(authStateProvider.select((s) => s.isAuthenticated));
  if (!isAuth) return false;
  final subsAsync = ref.watch(subscriptionsProvider);
  if (subsAsync.isLoading) return false;

  bool isCoachRatingsSlug(String? slug, String? name) {
    final s = slug?.trim().toLowerCase() ?? '';
    final n = name?.trim().toLowerCase() ?? '';
    return s == 'club_coach_ratings' ||
        s == 'coach_coach_ratings' ||
        s == 'member_coach_ratings' ||
        s.contains('coach_ratings') ||
        s.contains('coach_rating') ||
        s.contains('ratings_review') ||
        s.contains('rating') ||
        n.contains('unlock clubs & coach ratings') ||
        n.contains('unlock coach ratings') ||
        n.contains('unlock ratings & review') ||
        n.contains('unlock ratings and review') ||
        n.contains('ratings & review') ||
        n.contains('coach ratings') ||
        n.contains('coach rating');
  }

  // Strictly check subscriptions from /api/profile/subscriptions
  final subData = subsAsync.value;
  if (subData != null) {
    final paidSubs = subData.paidSubscriptions ?? [];
    for (final paid in paidSubs) {
      final details = paid.subscriptionDetail ?? [];
      for (final d in details) {
        if (isCoachRatingsSlug(
              d.membershipNameSlug,
              d.membershipPlanDetails?.name,
            ) ||
            isCoachRatingsSlug(
              d.membershipPlanDetails?.nameSlug,
              d.membershipPlanDetails?.name,
            )) {
          final status = d.itemSubscriptionStatus?.trim().toLowerCase() ?? '';
          return status == 'approved';
        }
      }
    }
  }

  return false;
});

/// Provider to fetch Free Membership Plan details by role:
/// GET /api/membership-plan-free?user_role={user_role}
final freeMembershipPlanProvider =
    FutureProvider.family<List<FreeMembershipPlanItem>, String>((ref, role) async {
  final normalizedRole = FreeMembershipPlanItem.normalizeRoleForApi(role);
  final url = ApiEndpoints.getMembershipPlanFreeUrl(normalizedRole);

  try {
    final storage = StorageService();
    final token = await storage.getString('auth_token');
    final headers = (token != null && token.isNotEmpty)
        ? {'Authorization': 'Bearer $token'}
        : null;

    final response = await NetworkClient().get<dynamic>(
      url,
      headers: headers,
      requiresAuth: false,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      final raw = response.dataOrThrow;
      dynamic dataList;
      if (raw is Map<String, dynamic>) {
        dataList = raw['data'];
      } else if (raw is List) {
        dataList = raw;
      }

      if (dataList is List) {
        return dataList
            .whereType<Map<String, dynamic>>()
            .map((e) => FreeMembershipPlanItem.fromJson(e))
            .toList();
      } else if (dataList is Map<String, dynamic>) {
        return [FreeMembershipPlanItem.fromJson(dataList)];
      }
    }
    return [];
  } catch (e) {
    rethrow;
  }
});

/// Provider to fetch Paid Services List by role:
/// GET /api/paid-services-list?user_role={user_role}
final paidServicesListProvider =
    FutureProvider.family<List<PaidService>, String>((ref, role) async {
  final normalizedRole = FreeMembershipPlanItem.normalizeRoleForApi(role);
  try {
    final authRepo = AuthRepository();
    final response = await authRepo.getPaidServicesList(normalizedRole);
    final services = response.data.where((s) => s.isDeleted == 0).toList();
    services.sort((a, b) => (a.sequenceNo ?? 0).compareTo(b.sequenceNo ?? 0));
    return services;
  } catch (e) {
    debugPrint('[paidServicesListProvider] Error fetching services for $normalizedRole: $e');
    return [];
  }
});




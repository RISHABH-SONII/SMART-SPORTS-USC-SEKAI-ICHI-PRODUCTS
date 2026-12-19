import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/repository/referral_repository.dart';

/// Provider for the Referral Repository
final referralRepositoryProvider = Provider<ReferralRepository>((ref) {
  return ReferralRepository();
});

/// State for the Referral Notifier
class ReferralState {
  final AsyncValue<ReferralListData> referrals;
  final int currentPage;
  final Map<String, dynamic>? filters;

  const ReferralState({required this.referrals, this.currentPage = 1, this.filters});

  ReferralState copyWith({
    AsyncValue<ReferralListData>? referrals,
    int? currentPage,
    Map<String, dynamic>? filters,
  }) {
    return ReferralState(
      referrals: referrals ?? this.referrals,
      currentPage: currentPage ?? this.currentPage,
      filters: filters ?? this.filters,
    );
  }
}

/// Notifier for managing Referral state and pagination
class ReferralNotifier extends StateNotifier<ReferralState> {
  final ReferralRepository _repository;

  ReferralNotifier(this._repository)
    : super(ReferralState(referrals: const AsyncValue.loading())) {
    fetchReferrals();
  }

  /// Initial fetch or refresh
  Future<void> fetchReferrals({
    Map<String, dynamic>? filters,
    int perPage = 10,
    int page = 1,
  }) async {
    state = state.copyWith(
      referrals: const AsyncValue.loading(),
      currentPage: page,
      filters: filters,
    );

    try {
      final result = await _repository.getReferrals(
        page: page,
        perPage: perPage,
        filters: filters,
      );
      state = state.copyWith(referrals: AsyncValue.data(result));
    } catch (e, st) {
      state = state.copyWith(referrals: AsyncValue.error(e, st));
    }
  }

  /// Fetch next page and append data
  Future<void> fetchNextPage() async {
    final currentData = state.referrals.asData?.value;
    if (currentData == null || currentData.currentPage >= currentData.lastPage) return;

    final nextPage = currentData.currentPage + 1;

    try {
      final result = await _repository.getReferrals(
        page: nextPage,
        perPage: currentData.perPage,
        filters: state.filters,
      );

      // Combine old and new data
      final combinedReferrals = [...currentData.data, ...result.data];

      // Create new list data object with updated current page and combined list
      final updatedResult = ReferralListData(
        currentPage: result.currentPage,
        data: combinedReferrals,
        firstPageUrl: result.firstPageUrl,
        from: result.from,
        lastPage: result.lastPage,
        lastPageUrl: result.lastPageUrl,
        links: result.links,
        nextPageUrl: result.nextPageUrl,
        path: result.path,
        perPage: result.perPage,
        prevPageUrl: result.prevPageUrl,
        to: result.to,
        total: result.total,
      );

      state = state.copyWith(
        referrals: AsyncValue.data(updatedResult),
        currentPage: nextPage,
      );
    } catch (e, st) {
      // We don't want to replace the whole list with an error,
      // maybe just log it or show a snackbar in the UI
      debugPrint('Error fetching next page: $e');
      debugPrint(st.toString());
    }
  }

  /// Resend referral invitation
  Future<void> resendReferral({
    required int referralId,
    required String email,
    required String message,
  }) async {
    await _repository.resendReferral(
      referralId: referralId,
      email: email,
      message: message,
    );
  }

  /// Delete a referral
  Future<void> deleteReferral(int referralId) async {
    await _repository.deleteReferral(referralId);

    // Optimistically remove from state if possible
    final currentData = state.referrals.asData?.value;
    if (currentData != null) {
      final updatedList = currentData.data.where((r) => r.id != referralId).toList();

      final updatedResult = ReferralListData(
        currentPage: currentData.currentPage,
        data: updatedList,
        firstPageUrl: currentData.firstPageUrl,
        from: currentData.from,
        lastPage: currentData.lastPage,
        lastPageUrl: currentData.lastPageUrl,
        links: currentData.links,
        nextPageUrl: currentData.nextPageUrl,
        path: currentData.path,
        perPage: currentData.perPage,
        prevPageUrl: currentData.prevPageUrl,
        to: currentData.to,
        total: currentData.total - 1, // decrement total
      );

      state = state.copyWith(referrals: AsyncValue.data(updatedResult));
    }
  }
}

/// Provider for the Referral Notifier
final referralProvider = StateNotifierProvider<ReferralNotifier, ReferralState>((ref) {
  final repository = ref.watch(referralRepositoryProvider);
  return ReferralNotifier(repository);
});

/// Provider for Referral Stats
final referralStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repository = ref.watch(referralRepositoryProvider);
  return await repository.getReferralStats();
});

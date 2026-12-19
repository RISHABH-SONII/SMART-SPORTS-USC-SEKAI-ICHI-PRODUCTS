import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';

import '../../core/services/storage_service.dart';
import 'landing_provider.dart';

const String onboardingStorageKey = 'has_seen_onboarding';

class OnboardingNotifier extends StateNotifier<int> {
  final StorageService _storageService;

  OnboardingNotifier(this._storageService) : super(0);

  void setPage(int index) {
    state = index;
  }

  Future<void> completeOnboarding() async {
    await _storageService.saveBool(onboardingStorageKey, true);
  }
}

final onboardingProvider = StateNotifierProvider<OnboardingNotifier, int>((ref) {
  return OnboardingNotifier(StorageService());
});

class FavouriteClubController {
  final Ref _ref;

  FavouriteClubController(this._ref);

  Future<void> toggleFavouriteClub(int branchId) async {
    final clubsRepo = _ref.read(clubsRepositoryProvider);
    final likeKey = 'club_$branchId';

    // Optimistic update for instant feedback
    _ref.read(likedItemsProvider.notifier).toggleLike(likeKey);

    try {
      await clubsRepo.toggleFavouriteWithBranchId(branchId: branchId);
    } catch (e) {
      debugPrint(
        '[FavouriteClubController] Error toggling favourite for branch $branchId: $e',
      );
      // Revert state back on failure
      _ref.read(likedItemsProvider.notifier).toggleLike(likeKey);
    }
  }
}

final favouriteClubControllerProvider = Provider<FavouriteClubController>((ref) {
  return FavouriteClubController(ref);
});

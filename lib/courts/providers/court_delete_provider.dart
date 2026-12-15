import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/delete_court.dart';
import '../repositories/club_court_repository.dart';
import 'club_court_repository_provider.dart';

final courtDeleteProvider = AsyncNotifierProvider<CourtDeleteNotifier, void>(
  CourtDeleteNotifier.new,
);

class CourtDeleteNotifier extends AsyncNotifier<void> {
  late final ClubCourtRepository _repository;

  @override
  Future<void> build() async {
    _repository = ref.read(clubCourtRepositoryProvider);
  }

  Future<DeleteCourtResponse> deleteCourt({
    required int courtId,
    required String lastDate,
  }) async {
    state = const AsyncLoading();

    try {
      final result = await _repository.deleteCourt(courtId: courtId, lastDate: lastDate);

      state = const AsyncData(null);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

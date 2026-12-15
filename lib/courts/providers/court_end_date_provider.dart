import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/court_end_date_response.dart';
import '../repositories/club_court_repository.dart';
import 'club_court_repository_provider.dart';

final courtEndDateProvider =
    AsyncNotifierProvider<CourtEndDateNotifier, CourtEndDateResponse?>(
      CourtEndDateNotifier.new,
    );

class CourtEndDateNotifier extends AsyncNotifier<CourtEndDateResponse?> {
  late final ClubCourtRepository _repository;

  @override
  Future<CourtEndDateResponse?> build() async {
    _repository = ref.read(clubCourtRepositoryProvider);
    return null;
  }

  Future<CourtEndDateResponse> getLastBookingDate({required int courtId}) async {
    state = const AsyncLoading();

    try {
      final result = await _repository.getCourtEndDate(courtId: courtId);
      state = AsyncData(result);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

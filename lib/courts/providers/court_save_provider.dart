import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/court_booking_response.dart';
import '../repositories/club_court_repository.dart';
import 'club_court_repository_provider.dart';

final courtSaveProvider = AsyncNotifierProvider<CourtSaveNotifier, CourtBookingResponse?>(
  CourtSaveNotifier.new,
);

class CourtSaveNotifier extends AsyncNotifier<CourtBookingResponse?> {
  late final ClubCourtRepository _repository;

  @override
  Future<CourtBookingResponse?> build() async {
    _repository = ref.read(clubCourtRepositoryProvider);
    return null;
  }

  /// One API handles both add and update.
  ///
  /// POST /api/club/court
  Future<CourtBookingResponse> save(Map<String, dynamic> body) async {
    state = const AsyncLoading();

    try {
      final result = await _repository.saveCourt(body: body);
      state = AsyncData(result);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

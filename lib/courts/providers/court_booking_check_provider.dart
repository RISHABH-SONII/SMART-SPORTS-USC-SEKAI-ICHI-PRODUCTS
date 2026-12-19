import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/check_court_booking_request.dart';
import '../models/check_court_booking_response.dart';
import '../repositories/club_court_repository.dart';
import 'club_court_repository_provider.dart';

final courtBookingCheckProvider =
    AsyncNotifierProvider<CourtBookingCheckNotifier, CheckCourtBookingResponse?>(
      CourtBookingCheckNotifier.new,
    );

class CourtBookingCheckNotifier extends AsyncNotifier<CheckCourtBookingResponse?> {
  late final ClubCourtRepository _repository;

  @override
  Future<CheckCourtBookingResponse?> build() async {
    _repository = ref.read(clubCourtRepositoryProvider);
    return null;
  }

  Future<CheckCourtBookingResponse> checkBooking(CheckCourtBookingRequest request) async {
    state = const AsyncLoading();

    try {
      final result = await _repository.checkCourtBooking(request);
      state = AsyncData(result);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/delete_court_schedule_response.dart';
import '../repositories/club_court_repository.dart';
import 'club_court_repository_provider.dart';

final courtScheduleDeleteProvider =
    AsyncNotifierProvider<CourtScheduleDeleteNotifier, DeleteCourtScheduleResponse?>(
      CourtScheduleDeleteNotifier.new,
    );

class CourtScheduleDeleteNotifier extends AsyncNotifier<DeleteCourtScheduleResponse?> {
  late final ClubCourtRepository _repository;

  @override
  Future<DeleteCourtScheduleResponse?> build() async {
    _repository = ref.read(clubCourtRepositoryProvider);
    return null;
  }

  Future<void> deleteSchedule({
    required int courtId,
    required String slotStartDate,
  }) async {
    state = const AsyncLoading();

    try {
      final result = await _repository.deleteCourtSchedule(
        courtId: courtId,
        slotStartDate: slotStartDate,
        slotEndDate: '',
      );
      state = AsyncData(result);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

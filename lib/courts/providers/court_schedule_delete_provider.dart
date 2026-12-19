import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/courts/repositories/club_court_repository.dart';

import '../models/delete_court_schedule_response.dart';
import '../models/schedule_validation_response.dart';
import 'club_court_repository_provider.dart';

final courtScheduleDeleteProvider =
    AsyncNotifierProvider<CourtScheduleDeleteNotifier, void>(
      CourtScheduleDeleteNotifier.new,
    );

class CourtScheduleDeleteNotifier extends AsyncNotifier<void> {
  late final ClubCourtRepository _repository;

  @override
  Future<void> build() async {
    _repository = ref.read(clubCourtRepositoryProvider);
  }

  Future<ScheduleValidationResponse> validateScheduleDelete({
    required int courtId,
    required String slotStartDate,
  }) async {
    state = const AsyncLoading();

    try {
      final result = await _repository.validateScheduleDelete(
        courtId: courtId,
        slotStartDate: slotStartDate,
      );

      state = const AsyncData(null);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<DeleteCourtScheduleResponse> deleteSchedule({
    required int courtId,
    required String slotStartDate,
    required String slotEndDate,
  }) async {
    state = const AsyncLoading();

    try {
      final result = await _repository.deleteCourtSchedule(
        courtId: courtId,
        slotStartDate: slotStartDate,
        slotEndDate: slotEndDate,
      );

      state = const AsyncData(null);
      return result;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../../courts/providers/court_schedule_provider.dart';
import '../mapper/court_schedule_mapper.dart';
import '../models/court_schedule_ui_model.dart';
import 'add_court_schedule_state.dart';

final addCourtScheduleControllerProvider =
    NotifierProvider<AddCourtScheduleController, AddCourtScheduleState>(
      AddCourtScheduleController.new,
    );

class AddCourtScheduleController extends Notifier<AddCourtScheduleState> {
  @override
  AddCourtScheduleState build() {
    return const AddCourtScheduleState();
  }

  Future<void> loadSchedule({required int branchId, required int sportId}) async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);

    try {
      final response = await ref.read(
        courtScheduleProvider((branchId: branchId, sportId: sportId)).future,
      );

      if (!ref.mounted) return;

      final uiData = CourtScheduleMapper.fromResponse(response);

      state = state.copyWith(
        isLoading: false,

        // Original API data for comparison before update.
        originalCourts: uiData.courts.map((e) => e.copy()).toList(),

        // Editable UI data.
        courts: uiData.courts.map((e) => e.copy()).toList(),

        offers: uiData.offers,
        billing: uiData.billing,
        coaches: uiData.coaches,
        clearErrorMessage: true,
      );
    } catch (e) {
      if (!ref.mounted) return;

      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void setCourts(List<CourtModel> courts) {
    state = state.copyWith(courts: courts);
  }

  void setOffers(List<Map<String, dynamic>> offers) {
    state = state.copyWith(offers: offers);
  }

  void setBilling(Map<String, dynamic> billing) {
    state = state.copyWith(billing: billing);
  }

  void setCoaches(List<Map<String, dynamic>> coaches) {
    state = state.copyWith(coaches: coaches);
  }

  List<CourtModel> getChangedExistingCourts() {
    final changedCourts = <CourtModel>[];

    for (final currentCourt in state.courts) {
      // New court. No need to check booking before update.
      if (currentCourt.courtId == null) continue;

      final originalCourtList = state.originalCourts.where(
        (court) => court.courtId == currentCourt.courtId,
      );

      if (originalCourtList.isEmpty) continue;

      final originalCourt = originalCourtList.first;

      final oldJson = jsonEncode(originalCourt.toComparableJson());
      final newJson = jsonEncode(currentCourt.toComparableJson());

      if (oldJson != newJson) {
        changedCourts.add(currentCourt);
      }
    }

    return changedCourts;
  }

  void removeCourtLocally(int courtIndex) {
    final updatedCourts = [...state.courts];

    if (courtIndex < 0 || courtIndex >= updatedCourts.length) return;

    updatedCourts.removeAt(courtIndex);

    state = state.copyWith(courts: updatedCourts);
  }

  void removeScheduleLocally({required int courtIndex, required int scheduleIndex}) {
    final updatedCourts = state.courts.map((e) => e.copy()).toList();

    if (courtIndex < 0 || courtIndex >= updatedCourts.length) return;

    final schedules = [...updatedCourts[courtIndex].schedules];

    if (scheduleIndex < 0 || scheduleIndex >= schedules.length) return;

    schedules.removeAt(scheduleIndex);

    updatedCourts[courtIndex] = updatedCourts[courtIndex].copy()..schedules = schedules;

    state = state.copyWith(courts: updatedCourts);
  }

  void clear() {
    state = const AddCourtScheduleState();
  }
}

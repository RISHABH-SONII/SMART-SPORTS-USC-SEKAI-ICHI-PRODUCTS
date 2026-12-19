import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../auth/providers/auth_provider.dart';
import '../../../../../core/exceptions/api_exception.dart';
import '../../../../../common/models/api_response.dart';
import '../models/business_days_model.dart';
import '../repository/business_days_repository.dart';

final businessDaysRepositoryProvider = Provider<BusinessDaysRepository>((ref) {
  return BusinessDaysRepository();
});

final businessDaysProvider = FutureProvider.autoDispose<BusinessDaysModel>((
  ref,
) async {
  // Re-fetch automatically when logged-in user changes
  ref.watch(authStateProvider.select((s) => s.user?.id));
  final repository = ref.watch(businessDaysRepositoryProvider);
  return repository.getBusinessDays();
});

class BusinessDaysControllerState {
  final BusinessDaysModel? initial;
  final BusinessDaysModel? draft;
  final bool isSaving;
  final String? deletingHolidayDate;
  final Set<String> newlyAddedHolidayDates;

  const BusinessDaysControllerState({
    this.initial,
    this.draft,
    this.isSaving = false,
    this.deletingHolidayDate,
    this.newlyAddedHolidayDates = const {},
  });

  bool get hasChanges {
    if (initial == null || draft == null) return false;
    return !initial!.hasSameSettings(draft!);
  }

  bool get hasEmptyNewHolidayName {
    if (draft == null || newlyAddedHolidayDates.isEmpty) return false;
    return draft!.listOfNationalHolidays.any(
      (h) =>
          newlyAddedHolidayDates.contains(
            NationalHolidayItem.normalizeApiDate(h.holidayDate),
          ) &&
          h.holidayName.trim().isEmpty,
    );
  }

  BusinessDaysControllerState copyWith({
    BusinessDaysModel? initial,
    BusinessDaysModel? draft,
    bool? isSaving,
    String? deletingHolidayDate,
    bool clearDeletingHolidayDate = false,
    Set<String>? newlyAddedHolidayDates,
  }) {
    return BusinessDaysControllerState(
      initial: initial ?? this.initial,
      draft: draft ?? this.draft,
      isSaving: isSaving ?? this.isSaving,
      deletingHolidayDate: clearDeletingHolidayDate
          ? null
          : (deletingHolidayDate ?? this.deletingHolidayDate),
      newlyAddedHolidayDates:
          newlyAddedHolidayDates ?? this.newlyAddedHolidayDates,
    );
  }
}

class BusinessDaysController extends Notifier<BusinessDaysControllerState> {
  @override
  BusinessDaysControllerState build() {
    ref.watch(authStateProvider.select((s) => s.user?.id));
    return const BusinessDaysControllerState();
  }

  void syncFromApi(BusinessDaysModel data) {
    if (state.isSaving || state.deletingHolidayDate != null) return;
    if (state.initial == null ||
        (!identical(state.initial, data) && !state.hasChanges)) {
      state = BusinessDaysControllerState(
        initial: data,
        draft: data,
        isSaving: false,
      );
    }
  }

  void discardChanges() {
    if (state.initial == null) return;
    state = BusinessDaysControllerState(
      initial: state.initial,
      draft: state.initial,
      isSaving: false,
      newlyAddedHolidayDates: const {},
    );
  }

  void toggleWeekday(
    String day,
    bool selected, {
    BusinessDaysModel? fallback,
  }) {
    final current = state.draft ?? fallback;
    if (current == null) return;
    final updated = List<String>.from(current.weekdays);
    if (selected) {
      if (!updated.contains(day)) updated.add(day);
    } else {
      updated.remove(day);
    }
    state = state.copyWith(
      initial: state.initial ?? current,
      draft: current.copyWith(weekdays: updated),
    );
  }

  void toggleWeekend(
    String day,
    bool selected, {
    BusinessDaysModel? fallback,
  }) {
    final current = state.draft ?? fallback;
    if (current == null) return;
    final updated = List<String>.from(current.weekends);
    if (selected) {
      if (!updated.contains(day)) updated.add(day);
    } else {
      updated.remove(day);
    }
    state = state.copyWith(
      initial: state.initial ?? current,
      draft: current.copyWith(weekends: updated),
    );
  }

  void toggleCourtClosed(
    String day,
    bool isClosed, {
    BusinessDaysModel? fallback,
  }) {
    final current = state.draft ?? fallback;
    if (current == null) return;
    final updated = List<CourtClosedDayItem>.from(current.courtClosed);
    final idx = updated.indexWhere((e) => e.dayName == day);
    final closedValue = isClosed ? 1 : 0;
    if (idx != -1) {
      updated[idx] = updated[idx].copyWith(isClosed: closedValue);
    } else {
      updated.add(CourtClosedDayItem(dayName: day, isClosed: closedValue));
    }
    state = state.copyWith(
      initial: state.initial ?? current,
      draft: current.copyWith(courtClosed: updated),
    );
  }

  void addHoliday(
    NationalHolidayItem item, {
    BusinessDaysModel? fallback,
  }) {
    final current = state.draft ?? fallback;
    if (current == null) return;
    final updated = List<NationalHolidayItem>.from(
      current.listOfNationalHolidays,
    )..add(item);
    final updatedNewDates = Set<String>.from(state.newlyAddedHolidayDates)
      ..add(NationalHolidayItem.normalizeApiDate(item.holidayDate));
    state = state.copyWith(
      initial: state.initial ?? current,
      draft: current.copyWith(listOfNationalHolidays: updated),
      newlyAddedHolidayDates: updatedNewDates,
    );
  }

  void updateHoliday(
    int index,
    NationalHolidayItem item, {
    BusinessDaysModel? fallback,
  }) {
    final current = state.draft ?? fallback;
    if (current == null) return;
    if (index < 0 || index >= current.listOfNationalHolidays.length) return;
    final oldDate = NationalHolidayItem.normalizeApiDate(
      current.listOfNationalHolidays[index].holidayDate,
    );
    final newDate = NationalHolidayItem.normalizeApiDate(item.holidayDate);
    final updated = List<NationalHolidayItem>.from(
      current.listOfNationalHolidays,
    );
    updated[index] = item;
    var updatedNewDates = state.newlyAddedHolidayDates;
    if (updatedNewDates.contains(oldDate) && oldDate != newDate) {
      updatedNewDates = Set<String>.from(updatedNewDates)
        ..remove(oldDate)
        ..add(newDate);
    }
    state = state.copyWith(
      initial: state.initial ?? current,
      draft: current.copyWith(listOfNationalHolidays: updated),
      newlyAddedHolidayDates: updatedNewDates,
    );
  }

  Future<ApiResponse<dynamic>?> deleteHoliday(
    int index, {
    BusinessDaysModel? fallback,
  }) async {
    final current = state.draft ?? fallback;
    if (current == null) return null;
    if (index < 0 || index >= current.listOfNationalHolidays.length) return null;

    final targetHoliday = current.listOfNationalHolidays[index];
    final holidayDate = NationalHolidayItem.normalizeApiDate(
      targetHoliday.holidayDate,
    );
    if (state.deletingHolidayDate != null) return null;

    final currentInitial = state.initial ?? current;
    final isSavedOnServer = currentInitial.listOfNationalHolidays.any(
      (h) => NationalHolidayItem.normalizeApiDate(h.holidayDate) == holidayDate,
    );

    if (!isSavedOnServer) {
      final updatedDraft = List<NationalHolidayItem>.from(
        current.listOfNationalHolidays,
      )..removeAt(index);
      final updatedNewDates = Set<String>.from(state.newlyAddedHolidayDates)
        ..remove(holidayDate);
      state = state.copyWith(
        initial: state.initial ?? current,
        draft: current.copyWith(listOfNationalHolidays: updatedDraft),
        newlyAddedHolidayDates: updatedNewDates,
      );
      return null;
    }

    state = state.copyWith(
      initial: currentInitial,
      draft: current,
      deletingHolidayDate: holidayDate,
    );

    try {
      final repo = ref.read(businessDaysRepositoryProvider);
      final response = await repo.deleteHoliday(holidayDate);
      if (response.success) {
        final syncedModel = await ref.refresh(businessDaysProvider.future);
        state = state.copyWith(
          initial: syncedModel,
          draft: syncedModel,
          clearDeletingHolidayDate: true,
          newlyAddedHolidayDates: const {},
        );
      } else {
        state = state.copyWith(clearDeletingHolidayDate: true);
      }
      return response;
    } catch (_) {
      state = state.copyWith(clearDeletingHolidayDate: true);
      rethrow;
    }
  }

  Future<ApiResponse<BusinessDaysModel?>> saveBusinessDays() async {
    final draft = state.draft;
    if (draft == null) {
      throw ApiException(
        message: 'Business days data is not loaded yet.',
        statusCode: 0,
      );
    }
    state = state.copyWith(isSaving: true);
    try {
      final repo = ref.read(businessDaysRepositoryProvider);
      final response = await repo.updateBusinessDays(draft);
      if (response.success) {
        BusinessDaysModel syncedModel = response.data ?? draft;
        try {
          syncedModel = await ref.refresh(businessDaysProvider.future);
        } catch (_) {
          // Keep saved snapshot if background GET refresh fails.
        }
        state = state.copyWith(
          initial: syncedModel,
          draft: syncedModel,
          isSaving: false,
          newlyAddedHolidayDates: const {},
        );
      } else {
        state = state.copyWith(isSaving: false);
      }
      return response;
    } catch (_) {
      state = state.copyWith(isSaving: false);
      rethrow;
    }
  }
}

final businessDaysControllerProvider = NotifierProvider.autoDispose<
    BusinessDaysController, BusinessDaysControllerState>(
  BusinessDaysController.new,
);

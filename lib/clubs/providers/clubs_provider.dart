import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/common/models/api_models.dart' hide ClubListResponse;

import '../../auth/providers/auth_provider.dart';
import '../../bookings/providers/sports_provider.dart';
import '../../clubs/models/city_response.dart';
import '../../clubs/models/club_list_response.dart';
import '../../clubs/models/toggle_favourite_response.dart';
import '../../clubs/repositories/clubs_repository.dart';
import '../../common/models/club_item.dart';

final clubsRepositoryProvider = Provider<ClubsRepository>((ref) {
  return ClubsRepository();
});

final citiesProvider = FutureProvider.autoDispose<List<CityItem>>((ref) async {
  final repo = ref.read(clubsRepositoryProvider);
  final user = ref.watch(currentUserProvider);
  final citySearch = user?.city ?? 'Mumbai';
  final response = await repo.getCities(citySearch);
  return response.data;
});

class ClubTypeNotifier extends Notifier<String> {
  @override
  String build() => 'all_clubs';

  void setType(String type) {
    state = type;
  }
}

final clubTypeProvider = NotifierProvider<ClubTypeNotifier, String>(ClubTypeNotifier.new);

final selectedStatusProvider = NotifierProvider<SelectedStatusNotifier, String?>(
  SelectedStatusNotifier.new,
);

class SelectedStatusNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setStatus(String? value) {
    state = value;
  }
}

final selectedStartTimeProvider = NotifierProvider<SelectedStartTimeNotifier, String?>(
  SelectedStartTimeNotifier.new,
);

class SelectedStartTimeNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setStartTime(String? value) {
    state = value;
  }
}

final selectedEndTimeProvider = NotifierProvider<SelectedEndTimeNotifier, String?>(
  SelectedEndTimeNotifier.new,
);

class SelectedEndTimeNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setEndTime(String? value) {
    state = value;
  }
}

final selectedDayProvider = NotifierProvider<SelectedDayNotifier, String?>(
  SelectedDayNotifier.new,
);

class SelectedDayNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setDay(String? value) {
    state = value;
  }
}

final selectedStartDateProvider = NotifierProvider<SelectedStartDateNotifier, String?>(
  SelectedStartDateNotifier.new,
);

class SelectedStartDateNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setStartDate(String? value) {
    state = value;
  }
}

final selectedEndDateProvider = NotifierProvider<SelectedEndDateNotifier, String?>(
  SelectedEndDateNotifier.new,
);

class SelectedEndDateNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setEndDate(String? value) {
    state = value;
  }
}

final selectedClubNameProvider = StateProvider<String?>((ref) => null);
final selectedCoachProvider = StateProvider<String?>((ref) => null);
final selectedRatingProvider = StateProvider<String?>((ref) => null);
final selectedLocationCityProvider = StateProvider<String?>((ref) => null);
final customSportNameProvider = StateProvider<String?>((ref) => null);
final selectedCommonSearchProvider = StateProvider<String?>((ref) => null);
final selectedClubPageProvider = StateProvider<int>((ref) => 1);
final selectedClubPerPageProvider = StateProvider<int>((ref) => 10);

Future<ClubListResponse> _fetchClubsWithFilters(
  Ref ref, {
  required bool watchFilters,
  int? page,
  int? perPage,
}) async {
  final readOrWatch = watchFilters ? ref.watch : ref.read;

  final type = readOrWatch(clubTypeProvider);
  final selectedSportId = readOrWatch(selectedSportProvider);
  final sportsAsync = readOrWatch(sportsProvider);
  final selectedStatus = readOrWatch(selectedStatusProvider);
  final selectedStartTime = readOrWatch(selectedStartTimeProvider);
  final selectedEndTime = readOrWatch(selectedEndTimeProvider);
  final selectedDay = readOrWatch(selectedDayProvider);
  final selectedStartDate = readOrWatch(selectedStartDateProvider);
  final selectedEndDate = readOrWatch(selectedEndDateProvider);
  final selectedClubName = readOrWatch(selectedClubNameProvider);
  final selectedCoach = readOrWatch(selectedCoachProvider);
  final selectedRating = readOrWatch(selectedRatingProvider);
  final selectedLocationCity = readOrWatch(selectedLocationCityProvider);
  final customSportName = readOrWatch(customSportNameProvider);
  final selectedCommonSearch = readOrWatch(selectedCommonSearchProvider);

  String? selectedSportName = customSportName;
  final sports = sportsAsync.value ?? <Sport>[];

  if (selectedSportName == null && selectedSportId != null) {
    for (final sport in sports) {
      if (sport.id == selectedSportId) {
        selectedSportName = sport.sportsName;
        break;
      }
    }
  }

  final repo = ref.read(clubsRepositoryProvider);
  return repo.getClubs(
    type: type,
    sport: selectedSportName,
    status: selectedStatus,
    startTime: selectedStartTime,
    endTime: selectedEndTime,
    days: selectedDay,
    startDate: selectedStartDate,
    endDate: selectedEndDate,
    clubName: selectedClubName,
    coach: selectedCoach,
    rating: selectedRating,
    locationCity: selectedLocationCity,
    commonSearch: selectedCommonSearch,
    page: page,
    perPage: perPage,
  );
}

class PaginatedClubsNotifier extends AsyncNotifier<ClubListResponse> {
  @override
  Future<ClubListResponse> build() async {
    final page = ref.watch(selectedClubPageProvider);
    final perPage = ref.watch(selectedClubPerPageProvider);
    return _fetchClubsWithFilters(
      ref,
      watchFilters: true,
      page: perPage > 0 ? page : null,
      perPage: perPage > 0 ? perPage : null,
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final page = ref.read(selectedClubPageProvider);
      final perPage = ref.read(selectedClubPerPageProvider);
      return _fetchClubsWithFilters(
        ref,
        watchFilters: false,
        page: perPage > 0 ? page : null,
        perPage: perPage > 0 ? perPage : null,
      );
    });
  }
}

final paginatedClubsProvider =
    AsyncNotifierProvider<PaginatedClubsNotifier, ClubListResponse>(
      PaginatedClubsNotifier.new,
    );

class ClubsNotifier extends AsyncNotifier<List<ClubItem>> {
  @override
  Future<List<ClubItem>> build() async {
    final response = await _fetchClubsWithFilters(ref, watchFilters: true);
    return response.data;
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final response = await _fetchClubsWithFilters(ref, watchFilters: false);
      return response.data;
    });
  }
}

final clubsProvider = AsyncNotifierProvider<ClubsNotifier, List<ClubItem>>(
  ClubsNotifier.new,
);

final clubFavouriteProvider =
    StateNotifierProvider.family<ClubFavouriteNotifier, AsyncValue<bool>, int>(
      (ref, clubId) => ClubFavouriteNotifier(ref, clubId),
    );

class ClubFavouriteNotifier extends StateNotifier<AsyncValue<bool>> {
  final Ref ref;
  final int clubId;

  ClubFavouriteNotifier(this.ref, this.clubId) : super(const AsyncLoading());

  Future<ToggleFavouriteResponse?> toggleFavouriteWithClubId() async {
    final currentValue = state.value ?? false;

    // optimistic update
    state = AsyncData(!currentValue);

    try {
      final repo = ref.read(clubsRepositoryProvider);
      final response = await repo.toggleFavouriteWithClubId(clubId);

      state = AsyncData(response.isFavorite == 1);
      return response;
    } catch (e, st) {
      state = AsyncError(e, st);
      state = AsyncData(currentValue);
      return null;
    }
  }

  void setInitialValue(bool value) {
    if (state is AsyncLoading) {
      state = AsyncData(value);
    }
  }
}

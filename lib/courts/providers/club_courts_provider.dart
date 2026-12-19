// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../../role_specific/club/models/club_courts_response.dart';
// import '../models/courts_filter.dart';
// import '../repositories/club_court_repository.dart';
// import 'club_court_repository_provider.dart';
// import 'courts_filter_provider.dart';
// import 'package:flutter_riverpod/legacy.dart';
//
// final clubCourtsProvider =
// AsyncNotifierProvider<ClubCourtsNotifier, ClubCourtsResponse>(
//   ClubCourtsNotifier.new,
// );
//
// class ClubCourtsNotifier
//     extends AsyncNotifier<ClubCourtsResponse> {
//
//   late ClubCourtRepository _repository;
//
//   @override
//   Future<ClubCourtsResponse> build() async {
//     _repository = ref.read(clubCourtRepositoryProvider);
//
//     final filter = ref.watch(courtsFilterProvider);
//
//     return await _repository.getClubCourts(
//       filter: filter,
//     );
//   }
//
//   /// 🔄 Refresh manually
//   Future<void> refreshData() async {
//     state = const AsyncLoading();
//     state = await AsyncValue.guard(() async {
//       final filter = ref.read(courtsFilterProvider);
//       return _repository.getClubCourts(filter: filter);
//     });
//   }
//
//   /// 🔁 Update filter and auto reload
//   void updateFilter(CourtsFilter newFilter) {
//     ref.read(courtsFilterProvider.notifier).state =
//         newFilter;
//
//     ref.invalidateSelf(); // triggers rebuild()
//   }
// }

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/courts/models/club_courts_response.dart';

import '../models/courts_filter.dart';
import '../repositories/club_court_repository.dart';
import 'club_court_repository_provider.dart';
import 'courts_filter_provider.dart';

final clubCourtsProvider = AsyncNotifierProvider<ClubCourtsNotifier, ClubCourtsResponse>(
  ClubCourtsNotifier.new,
);

class ClubCourtsNotifier extends AsyncNotifier<ClubCourtsResponse> {
  late ClubCourtRepository _repository;

  @override
  Future<ClubCourtsResponse> build() async {
    _repository = ref.read(clubCourtRepositoryProvider);

    final filter = ref.watch(courtsFilterProvider);

    return await _repository.getClubCourts(filter: filter);
  }

  /// 🔄 Refresh manually
  Future<void> refreshData() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final filter = ref.read(courtsFilterProvider);
      return _repository.getClubCourts(filter: filter);
    });
  }

  /// 🔁 Update filter and auto reload
  void updateFilter(CourtsFilter newFilter) {
    ref.read(courtsFilterProvider.notifier).state = newFilter;

    // ref.invalidateSelf(); // triggers rebuild()
  }
}

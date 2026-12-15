import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';

import '../../common/models/nearby_club_branch.dart';

class NearbyClubsNotifier extends StateNotifier<AsyncValue<List<NearbyClubBranch>>> {
  final Ref ref;

  NearbyClubsNotifier(this.ref) : super(const AsyncValue.data([]));

  Future<void> fetchNearbyClubs({
    dynamic distanceFrom = '',
    dynamic distanceTo = '',
    dynamic lat = '',
    dynamic lon = '',
    String type = 'all_clubs',
    String? startDate = '',
    String? endDate = '',
    String? startTime = '',
    String? endTime = '',
    String? status = 'active',
    String? date,
    String? sportName,
    String? cityName,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(clubsRepositoryProvider);
      return await repo.getNearbyBranches(
        distanceFrom: distanceFrom,
        distanceTo: distanceTo,
        type: type,
        userLatitude: lat,
        userLongitude: lon,
        startDate: startDate,
        endDate: endDate,
        startTime: startTime,
        endTime: endTime,
        status: status,
        date: date,
        sport: sportName,
        cityName: cityName,
      );
    });
  }
}

final nearbyClubsProvider =
    StateNotifierProvider.autoDispose<
      NearbyClubsNotifier,
      AsyncValue<List<NearbyClubBranch>>
    >((ref) {
      return NearbyClubsNotifier(ref);
    });

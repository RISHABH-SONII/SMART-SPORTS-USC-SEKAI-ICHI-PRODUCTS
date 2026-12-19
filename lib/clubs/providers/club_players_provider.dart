import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import '../models/club_players_response.dart';
import 'clubs_provider.dart';

final clubPlayersParamsProvider = StateProvider<Map<String, dynamic>>((ref) {
  return {
    'page': 1,
    'perPage': 10,
    'playerName': '',
    'age': '',
    'skillLevel': '',
    'preferredName': '',
    'preferredTime': '',
    'sortBy': null,
    'sortOrder': null,
    'type': 'branch',
  };
});

final clubPlayersProvider = FutureProvider.autoDispose.family<ClubPlayersResponse, int>((ref, clubId) async {
  final params = ref.watch(clubPlayersParamsProvider);
  final repo = ref.watch(clubsRepositoryProvider);
 print('Fetching club players for clubId: $clubId with params: $params');
  return repo.getClubPlayers(
    clubId: clubId,
    page: (params['page'] as int?) ?? 1,
    perPage: (params['perPage'] as int?) ?? 10,
    playerName: params['playerName'] as String?,
    age: params['age'] as String?,
    skillLevel: params['skillLevel'] as String?,
    preferredName: params['preferredName'] ,
    preferredTime: params['preferredTime'],
    sortBy: params['sortBy'] as String?,
    sortOrder: params['sortOrder'] as String?,
    type: params['type'] as String? ?? 'branch',
  );
});



final preferredTimeProvider = StateProvider<String?>((ref) => null);

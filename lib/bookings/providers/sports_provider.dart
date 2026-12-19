import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/common/models/api_models.dart';

import '../repository/sports_repository.dart';

final sportsRepositoryProvider = Provider<SportsRepository>((ref) {
  return SportsRepository();
});

// final selectedSportProvider = StateProvider<String?>((ref) => null);
// final selectedSportProvider = StateProvider<Sport?>((ref) => null);
final selectedSportProvider = StateProvider<int?>((ref) => null);

final sportsProvider = FutureProvider.autoDispose<List<Sport>>((ref) async {
  final repo = ref.read(sportsRepositoryProvider);
  return repo.fetchSports();
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';

import '../../clubs/models/city_response.dart';


final citySearchQueryProvider = StateProvider<String?>((ref) => null);


final citySearchResultsProvider = FutureProvider.autoDispose<List<CityItem>?>((
  ref,
) async {
  final query = ref.watch(citySearchQueryProvider);
  if (query == null || query.trim().isEmpty) return null;

  final repo = ref.read(clubsRepositoryProvider);
  final response = await repo.getCities(query.trim());
  return response.data;
});

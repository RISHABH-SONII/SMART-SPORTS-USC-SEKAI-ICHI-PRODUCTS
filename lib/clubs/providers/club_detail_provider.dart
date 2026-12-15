import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/clubs/providers/clubs_provider.dart';

import '../models/club_detail_response.dart';

final clubDetailProvider = FutureProvider.autoDispose.family<ClubDetailResponse, int>((
  ref,
  clubId,
) async {
  final repo = ref.read(clubsRepositoryProvider);
  return repo.getClubById(clubId);
});

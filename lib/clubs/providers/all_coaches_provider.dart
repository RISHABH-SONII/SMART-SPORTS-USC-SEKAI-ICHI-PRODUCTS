import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/all_coaches_response.dart';
import '../repositories/clubs_repository.dart';
import 'clubs_provider.dart';

DateTime? allCoachesLastFetchedAt;

Future<AllCoachesResponse> _fetchCoachesPageWithRetry(
  ClubsRepository repo, {
  required int page,
  required int perPage,
}) async {
  try {
    return await repo.getAllCoaches(page: page, perPage: perPage);
  } catch (_) {
    // Retry once on transient timeout / network blip
    return await repo.getAllCoaches(page: page, perPage: perPage);
  }
}

final allCoachesProvider =
    FutureProvider<List<AllCoachModel>>((ref) async {
  final repo = ref.read(clubsRepositoryProvider);
  const int perPage = 50;
  try {
    // 1. Fetch first page with smaller page size to avoid S3 presign timeouts
    final firstPage = await _fetchCoachesPageWithRetry(
      repo,
      page: 1,
      perPage: perPage,
    );
    final allCoaches = List<AllCoachModel>.from(firstPage.coaches);

    // 2. Fetch remaining pages sequentially with per-page error isolation
    // so one slow/timed-out page does not discard already-loaded coaches.
    if (firstPage.lastPage > 1) {
      for (int p = 2; p <= firstPage.lastPage; p++) {
        try {
          final pageResp = await _fetchCoachesPageWithRetry(
            repo,
            page: p,
            perPage: perPage,
          );
          allCoaches.addAll(pageResp.coaches);
        } catch (pageErr) {
          print('⚠️ [allCoachesProvider] Failed loading page $p: $pageErr');
        }
      }
    }
    // 3. Deduplicate coaches across pagination
    final Map<String, AllCoachModel> uniqueMap = {};
    for (final c in allCoaches) {
      final id = c.coachId != 0 ? c.coachId : c.userId;
      final nameLower = c.coachName.trim().toLowerCase();
      final key = id != 0 ? 'id_$id' : 'name_$nameLower';
      if (!uniqueMap.containsKey(key)) {
        uniqueMap[key] = c;
      }
    }
    final deduplicatedCoaches = uniqueMap.values.toList();
    allCoachesLastFetchedAt = DateTime.now();
    print('🎯 [allCoachesProvider] Fetched ${allCoaches.length} coaches, deduplicated to ${deduplicatedCoaches.length}');
    return deduplicatedCoaches;
  } catch (e, stack) {
    print('❌ [allCoachesProvider] Error fetching coaches: $e\n$stack');
    rethrow;
  }
});

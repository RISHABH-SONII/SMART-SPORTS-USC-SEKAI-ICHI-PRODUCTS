import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/courts/models/rating_review_response.dart';
import 'package:smart_sports/courts/providers/club_court_repository_provider.dart';

final ratingReviewsParamsProvider = StateProvider<Map<String, dynamic>>((ref) {
  return {
    'page': 1,
    'perPage': 10,
    'search': '',
    'commonSearch': '',
    'userSearch': '',
    'ratingSearch': '',
    'reviewSearch': '',
    'dateFrom': null,
    'dateTo': null,
    'sortBy': 'rating',
    'sortOrder': 'desc',
  };
});

final ratingReviewsProvider = FutureProvider.autoDispose.family<RatingReviewResponse, int>((ref, roleId) async {
  final params = ref.watch(ratingReviewsParamsProvider);
  final repo = ref.watch(clubCourtRepositoryProvider);
  
  return repo.getRatingReviews(
    roleType: 'club',
    roleId: roleId,
    page: (params['page'] as int?) ?? 1,
    perPage: (params['perPage'] as int?) ?? 10,
    search: params['search'] as String?,
    commonSearch: params['commonSearch'] as String?,
    userSearch: params['userSearch'] as String?,
    ratingSearch: params['ratingSearch'] as String?,
    reviewSearch: params['reviewSearch'] as String?,
    dateFrom: params['dateFrom'] as String?,
    dateTo: params['dateTo'] as String?,
    sortBy: params['sortBy'] as String? ?? 'rating',
    sortOrder: params['sortOrder'] as String? ?? 'desc',
  );
});

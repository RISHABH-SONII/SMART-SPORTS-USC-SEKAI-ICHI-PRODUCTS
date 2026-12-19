// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../repositories/club_repository.dart';
// import '../models/branch_sports_response.dart';
//
// // Repo provider
// final clubRepositoryProvider = Provider<ClubRepository>((ref) {
//   return ClubRepository();
// });
//
// // AsyncNotifier (Riverpod v3 correct way)
// class BranchSportsNotifier extends AsyncNotifier<List<BranchItem>> {
//   @override
//   Future<List<BranchItem>> build() async {
//     final repo = ref.read(clubRepositoryProvider);
//     final res = await repo.getBranchSports();
//     return res.data;
//   }
//
//   Future<void> refresh() async {
//     state = const AsyncLoading();
//     state = await AsyncValue.guard(() async {
//       final repo = ref.read(clubRepositoryProvider);
//       final res = await repo.getBranchSports();
//       return res.data;
//     });
//   }
// }
//
// // Provider
// final branchSportsProvider =
// AsyncNotifierProvider<BranchSportsNotifier, List<BranchItem>>(
//   BranchSportsNotifier.new,
// );

// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../../role_specific/club/models/branch_sports_response.dart';
// import 'club_court_repository_provider.dart';
//
// final branchSportsProvider =
// FutureProvider<BranchSportsResponse>((ref) async {
//   final repo = ref.read(clubCourtRepositoryProvider);
//   return repo.getBranchSports();
// });

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/branch_sports_response.dart';
import 'club_court_repository_provider.dart';

final branchSportsProvider = FutureProvider<BranchSportsResponse>((ref) async {
  final repo = ref.read(clubCourtRepositoryProvider);
  return repo.getBranchSports();
});

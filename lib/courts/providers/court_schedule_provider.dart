// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../repositories/club_repository.dart';
// import '../models/court_schedule_response.dart';
// import 'branch_sports_provider.dart';
//
// final courtScheduleProvider = FutureProvider.family<CourtScheduleData, ({int branchId, int sportId})>(
//       (ref, args) async {
//     final repo = ref.read(clubRepositoryProvider);
//     final res = await repo.getCourtSchedule(branchId: args.branchId, sportId: args.sportId);
//     return res.schedules;
//   },
// );
//
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../../../core/models/court_schedule_response.dart';
// import '../../../core/repositories/court_repository.dart';
//
// final courtRepositoryProvider = Provider<CourtRepository>((ref) {
//   return CourtRepository();
// });
//
// final courtScheduleProvider = FutureProvider.family<
//     CourtScheduleResponse,
//     ({int branchId, int sportId})>((ref, params) async {
//
//   final repository = ref.read(courtRepositoryProvider);
//
//   return repository.getCourtSchedules(
//     branchId: params.branchId,
//     sportId: params.sportId,
//   );
// });

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/courts/add_court_schedule/models/court_schedule_response.dart';

import 'club_court_repository_provider.dart';

final courtScheduleProvider =
    FutureProvider.family<CourtScheduleResponse, ({int branchId, int sportId})>((
      ref,
      params,
    ) async {
      final repo = ref.read(clubCourtRepositoryProvider);

      return await repo.getCourtById(branchId: params.branchId, sportId: params.sportId);
    });

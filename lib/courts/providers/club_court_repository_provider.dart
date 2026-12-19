// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import '../repositories/club_court_repository.dart';
//
// final clubCourtRepositoryProvider =
// Provider<ClubCourtRepository>((ref) {
//   return ClubCourtRepository();
// });

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/courts/models/court_specific_models/court_show_by_id_response.dart';
import 'package:smart_sports/courts/repositories/club_court_repository.dart';

import '../models/slots_response.dart';

final clubCourtRepositoryProvider = Provider<ClubCourtRepository>((ref) {
  return ClubCourtRepository();
});

// final slotsProvider = FutureProvider.family<
//     SlotsResponse,
//     ({int sportId, int clubId, String date})>((ref, params) async {
//
//   final repository = ref.read(clubCourtRepositoryProvider);
//
//   return repository.getSlots(
//     sportId: params.sportId,
//     clubId: params.clubId,
//     date: params.date,
//   );
// });

final slotsProvider =
    FutureProvider.family<
      SlotsResponse,
      ({int sportId, int clubId, int branchId, String? date})
    >((ref, params) async {
      final repository = ref.read(clubCourtRepositoryProvider);

      return repository.getSlots(
        sportId: params.sportId,
        clubId: params.clubId,
        branchId: params.branchId,
        date: params.date,
      );
    });

final courtShowByIdProvider =
    FutureProvider.family<
      CourtShowByIdResponse,
      ({int scheduleId, String? date, String? action, int? pageMonth})
    >((ref, params) async {
      final repository = ref.read(clubCourtRepositoryProvider);

      return repository.getCourtShowById(
        params.scheduleId,
        date: params.date,
        action: params.action,
        pageMonth: params.pageMonth,
      );
    });

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/slots_response.dart';
import 'club_court_repository_provider.dart';

final getSlotsProvider = FutureProvider.autoDispose
    .family<SlotsResponse, ({int sportId, int clubId, int branchId, String? date})>((
      ref,
      params,
    ) async {
      // 🔥 Debounce prevents multiple API calls
      await Future.delayed(const Duration(milliseconds: 400));

      final repo = ref.read(clubCourtRepositoryProvider);

      return repo.getSlots(
        sportId: params.sportId,
        clubId: params.clubId,
        branchId: params.branchId,
        date: params.date,
      );
    });

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/court_specific_models/court_show_by_id_response.dart';
import 'club_court_repository_provider.dart';

final courtShowByIdProvider = FutureProvider.autoDispose
    .family<
      CourtShowByIdResponse,
      ({int scheduleId, String? date, String? action, int? pageMonth})
    >((ref, params) async {
      final repo = ref.read(clubCourtRepositoryProvider);
      return repo.getCourtShowById(
        params.scheduleId,
        date: params.date,
        action: params.action,
        pageMonth: params.pageMonth,
      );
    });

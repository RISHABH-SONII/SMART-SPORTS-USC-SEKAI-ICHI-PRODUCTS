import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/court_image_upload_item.dart';
import '../models/court_image_upload_response.dart';
import '../repositories/club_court_repository.dart';
import 'club_court_repository_provider.dart';

final courtUploadImageProvider =
    AsyncNotifierProvider<CourtUploadImageNotifier, CourtImageUploadResponse?>(
      CourtUploadImageNotifier.new,
    );

class CourtUploadImageNotifier extends AsyncNotifier<CourtImageUploadResponse?> {
  late final ClubCourtRepository _repository;

  @override
  Future<CourtImageUploadResponse?> build() async {
    _repository = ref.read(clubCourtRepositoryProvider);
    return null;
  }

  Future<void> uploadImages({required List<CourtImageUploadItem> schedules}) async {
    state = const AsyncLoading();

    try {
      final result = await _repository.uploadCourtImages(schedules: schedules);
      state = AsyncData(result);
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }
}

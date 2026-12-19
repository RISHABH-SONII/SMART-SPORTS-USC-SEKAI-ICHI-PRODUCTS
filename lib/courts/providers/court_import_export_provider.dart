import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/courts/repositories/court_import_export_repository.dart';

import '../../common/models/api_response.dart';
import '../../core/network/network_client.dart';

final courtImportExportRepositoryProvider = Provider<CourtImportExportRepository>((ref) {
  final client = NetworkClient();
  return CourtImportExportRepository(client);
});

// ==================== EXPORT ====================

final courtExportProvider = FutureProvider<String>((ref) async {
  final repo = ref.read(courtImportExportRepositoryProvider);
  return await repo.exportSchedule();
});

// ==================== IMPORT VALIDATION ====================

final courtImportValidationProvider =
    FutureProvider.family<ApiResponse<Map<String, dynamic>>, File>((ref, file) async {
      final repo = ref.read(courtImportExportRepositoryProvider);
      return await repo.validateImport(file);
    });

// ==================== IMPORT ====================

final courtImportProvider =
    FutureProvider.family<ApiResponse<Map<String, dynamic>>, File>((ref, file) async {
      final repo = ref.read(courtImportExportRepositoryProvider);
      return await repo.importSchedule(file);
    });

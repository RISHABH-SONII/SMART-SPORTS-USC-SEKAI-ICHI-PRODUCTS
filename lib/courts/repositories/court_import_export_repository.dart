import 'dart:io';

import 'package:smart_sports/common/models/api_response.dart';
import 'package:smart_sports/common/repository/base_repository.dart';
import 'package:smart_sports/core/constants/api_endpoints.dart';
import 'package:smart_sports/core/exceptions/api_exception.dart';
import 'package:smart_sports/core/network/network_client.dart';

class CourtImportExportRepository extends BaseRepository {
  @override
  final NetworkClient networkClient;

  CourtImportExportRepository(this.networkClient);

  // ==================== EXPORT ====================

  Future<String> exportSchedule() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getClubCourtExportUrl(),
      fromJson: (data) => data as Map<String, dynamic>,
    );

    if (!response.success) {
      throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
    }

    return response.data?['file_url'] ?? '';
  }

  // ==================== IMPORT VALIDATION ====================

  Future<ApiResponse<Map<String, dynamic>>> validateImport(File file) async {
    return await networkClient.postMultipart<Map<String, dynamic>>(
      ApiEndpoints.getClubCourtImportValidationUrl(),
      fileFieldName: "file", // MUST MATCH BACKEND
      file: file,
      fromJson: (data) => data as Map<String, dynamic>,
    );
  }

  // ==================== IMPORT ====================

  Future<ApiResponse<Map<String, dynamic>>> importSchedule(File file) async {
    return await networkClient.postMultipart<Map<String, dynamic>>(
      ApiEndpoints.getClubCourtImportUrl(),
      fileFieldName: "file",
      file: file,
      fromJson: (data) => data as Map<String, dynamic>,
    );
  }
}

import 'package:smart_sports/common/models/api_models.dart';

import '../../common/repository/base_repository.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/exceptions/api_exception.dart';

class SportsRepository extends BaseRepository {
  Future<List<Sport>> fetchSports() async {
    final url = ApiEndpoints.getSportsListUrl(isActive: 1);

    final response = await networkClient.get<Map<String, dynamic>>(
      url,
      requiresAuth: true,
      fromJson: null,
    );

    if (response.success && response.hasData) {
      final json = response.dataOrThrow;

      final sports = (json['data'] as List).map((e) => Sport.fromJson(e)).toList();

      return sports;
    }

    throw ApiException(message: response.message, statusCode: response.statusCode ?? 0);
  }
}

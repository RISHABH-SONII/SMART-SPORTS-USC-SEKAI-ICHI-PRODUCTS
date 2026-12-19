import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/core/network/network_client.dart';
import 'package:smart_sports/shared/models/terms_of_service_model.dart';
import 'package:smart_sports/core/constants/api_endpoints.dart';

final termsOfServiceProvider = FutureProvider.autoDispose<TermsOfServiceModel?>(
  (ref) async {
    final networkClient = NetworkClient();
    try {
      final response = await networkClient.get<dynamic>(
        ApiEndpoints.getTermsOfServiceLatestUrl(),
      );

      if (response.success && response.data != null) {
        if (response.data is Map<String, dynamic>) {
          final responseData = response.data as Map<String, dynamic>;
          // Handle wrapped 'data' key if present
          final dataToParse = responseData.containsKey('data')
              ? responseData['data']
              : responseData;

          if (dataToParse != null && dataToParse is Map<String, dynamic>) {
            return TermsOfServiceModel.fromJson(dataToParse);
          }
        }
      }
    } catch (e) {
      // Rethrow so the exact API message can be displayed by the UI
      rethrow;
    }
    return null;
  },
);

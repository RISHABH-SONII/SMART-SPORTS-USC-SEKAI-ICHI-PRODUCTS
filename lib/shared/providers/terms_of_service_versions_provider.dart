import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smart_sports/core/network/network_client.dart';
import 'package:smart_sports/shared/models/terms_of_service_model.dart';
import 'package:smart_sports/core/constants/api_endpoints.dart';

final termsOfServiceVersionsProvider =
    FutureProvider.autoDispose<List<TermsOfServiceModel>>((ref) async {
      ref.keepAlive();
      final networkClient = NetworkClient();
      try {
        final response = await networkClient.get<dynamic>(
          ApiEndpoints.getTermsOfServiceVersionsUrl(),
        );

        if (response.success && response.data != null) {
          if (response.data is Map) {
            final responseData = response.data as Map;
            final dataToParse = responseData.containsKey('data')
                ? responseData['data']
                : responseData;

            if (dataToParse != null) {
              if (dataToParse is List) {
                return dataToParse
                    .where((e) => e != null)
                    .map(
                      (e) => TermsOfServiceModel.fromJson(
                        Map<String, dynamic>.from(e as Map),
                      ),
                    )
                    .toList();
              } else if (dataToParse is Map) {
                return [
                  TermsOfServiceModel.fromJson(
                    Map<String, dynamic>.from(dataToParse),
                  ),
                ];
              }
            }
          } else if (response.data is List) {
            return (response.data as List)
                .where((e) => e != null)
                .map(
                  (e) => TermsOfServiceModel.fromJson(
                    Map<String, dynamic>.from(e as Map),
                  ),
                )
                .toList();
          }
        }
      } catch (e, st) {
        print('Error parsing terms versions: $e\n$st');
        rethrow;
      }
      return [];
    });

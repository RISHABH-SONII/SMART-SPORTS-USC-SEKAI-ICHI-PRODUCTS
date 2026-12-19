import 'package:smart_sports/core/constants/api_endpoints.dart';
import 'package:smart_sports/core/network/network_client.dart';
import 'package:smart_sports/common/models/notification_model.dart';
import 'package:smart_sports/common/repository/base_repository.dart';

class NotificationRepository extends BaseRepository {
  Future<NotificationResponse> getNotifications() async {
    final response = await networkClient.get<Map<String, dynamic>>(
      ApiEndpoints.getNotificationsUrl(),
    );
    
    if (response.success && response.hasData) {
      return NotificationResponse.fromJson(response.dataOrThrow);
    }
    
    throw Exception(response.message ?? 'Failed to fetch notifications');
  }

  Future<bool> markNotificationAsRead(int notificationId) async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.markNotificationReadUrl(),
      body: {
        'notification_id': notificationId,
      },
    );

    return response.success;
  }

  Future<bool> markAllNotificationsAsRead() async {
    final response = await networkClient.post<Map<String, dynamic>>(
      ApiEndpoints.markNotificationReadUrl(),
      body: {
        'mark_all': true,
      },
    );

    return response.success;
  }
}

class NotificationResponse {
  final bool success;
  final int unreadCount;
  final List<ApiNotificationItem> notifications;

  NotificationResponse({
    required this.success,
    required this.unreadCount,
    required this.notifications,
  });

  factory NotificationResponse.fromJson(Map<String, dynamic> json) {
    List<dynamic> notifList = [];
    if (json['notifications'] is List) {
      notifList = json['notifications'] as List<dynamic>;
    } else if (json['notifications'] is Map) {
      final mapData = json['notifications'] as Map<String, dynamic>;
      notifList = mapData['data'] as List<dynamic>? ?? [];
    }

    return NotificationResponse(
      success: json['success'] ?? false,
      unreadCount: json['unread_count'] ?? 0,
      notifications: notifList
          .map((e) => ApiNotificationItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ApiNotificationItem {
  final int id;
  final String type;
  final String title;
  final String message;
  final int referenceId;
  final String referenceType;
  final int isRead;
  final String createdAt;

  ApiNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.referenceId,
    required this.referenceType,
    required this.isRead,
    required this.createdAt,
  });

  factory ApiNotificationItem.fromJson(Map<String, dynamic> json) {
    return ApiNotificationItem(
      id: json['id'] ?? 0,
      type: json['type'] ?? '',
      title: json['title'] ?? '',
      message: json['message'] ?? '',
      referenceId: json['reference_id'] ?? 0,
      referenceType: json['reference_type'] ?? '',
      isRead: json['is_read'] ?? 0,
      createdAt: json['created_at'] ?? '',
    );
  }
}

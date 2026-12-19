import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:smart_sports/common/models/notification_model.dart';
import 'package:smart_sports/core/repository/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository();
});

class NotificationsNotifier extends StateNotifier<AsyncValue<NotificationResponse>> {
  final NotificationRepository repository;

  NotificationsNotifier(this.repository) : super(const AsyncValue.loading()) {
    fetchNotifications();
  }

  Future<void> fetchNotifications() async {
    state = const AsyncValue.loading();
    try {
      final response = await repository.getNotifications();
      state = AsyncValue.data(response);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> markAsRead(int notificationId) async {
    // Optimistic update
    final previousState = state;
    if (state is AsyncData<NotificationResponse> && state.value != null) {
      final currentData = state.value!;
      
      final updatedNotifications = currentData.notifications.map((n) {
        if (n.id == notificationId) {
          return ApiNotificationItem(
            id: n.id,
            type: n.type,
            title: n.title,
            message: n.message,
            referenceId: n.referenceId,
            referenceType: n.referenceType,
            isRead: 1, // Mark as read locally
            createdAt: n.createdAt,
          );
        }
        return n;
      }).toList();

      state = AsyncValue.data(NotificationResponse(
        success: currentData.success,
        unreadCount: (currentData.unreadCount > 0) ? currentData.unreadCount - 1 : 0,
        notifications: updatedNotifications,
      ));
    }

    try {
      await repository.markNotificationAsRead(notificationId);
    } catch (e) {
      // Revert on failure
      state = previousState;
    }
  }

  Future<void> markAllAsRead() async {
    // Optimistic update
    final previousState = state;
    if (state is AsyncData<NotificationResponse> && state.value != null) {
      final currentData = state.value!;
      
      final updatedNotifications = currentData.notifications.map((n) {
        if (n.isRead == 0) {
          return ApiNotificationItem(
            id: n.id,
            type: n.type,
            title: n.title,
            message: n.message,
            referenceId: n.referenceId,
            referenceType: n.referenceType,
            isRead: 1, // Mark as read locally
            createdAt: n.createdAt,
          );
        }
        return n;
      }).toList();

      state = AsyncValue.data(NotificationResponse(
        success: currentData.success,
        unreadCount: 0,
        notifications: updatedNotifications,
      ));
    }

    try {
      await repository.markAllNotificationsAsRead();
    } catch (e) {
      // Revert on failure
      state = previousState;
    }
  }
}

final notificationsProvider = StateNotifierProvider.autoDispose<NotificationsNotifier, AsyncValue<NotificationResponse>>(
  (ref) => NotificationsNotifier(ref.read(notificationRepositoryProvider)),
);

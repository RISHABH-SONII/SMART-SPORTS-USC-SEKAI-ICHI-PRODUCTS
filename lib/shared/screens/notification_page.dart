import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_sports/core/theme/app_theme.dart';
import 'package:smart_sports/shared/widgets/custom_app_bar.dart';
import 'package:smart_sports/shared/widgets/search_menu_bar.dart';
import 'package:smart_sports/shared/providers/notification_provider.dart';
import 'package:smart_sports/auth/providers/auth_provider.dart';
import 'package:smart_sports/role_specific/common/role_router.dart';
import 'package:smart_sports/shared/widgets/role_sidebar.dart';
import 'package:smart_sports/shared/navigation/role_navigation_manager.dart';
import 'package:smart_sports/core/utils/auth_utils.dart';
import 'package:smart_sports/bookings/providers/booking_provider.dart';
import 'package:smart_sports/bookings/screens/view_booking_screen.dart';
import 'package:smart_sports/core/widgets/loading_widget.dart';
import 'package:smart_sports/role_specific/for_all/transactions/common_transactions_page.dart';

class NotificationPage extends ConsumerStatefulWidget {
  const NotificationPage({super.key});

  @override
  ConsumerState<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends ConsumerState<NotificationPage> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final authState = ref.watch(authStateProvider);
    final userRole = authState.user?.role?.toUserRole();

    return Scaffold(
      backgroundColor: const Color(0xFFF1F6FA),
      appBar: CustomAppBar(
        title: 'NOTIFICATIONS',
        role: userRole,
        backgroundColor: const Color(0xFFF1F6FA),
        actions: [
          GestureDetector(
            onTap: () async {
              AppLoader.show(context);
              try {
                await ref.read(notificationsProvider.notifier).markAllAsRead();
              } finally {
                if (context.mounted) {
                  AppLoader.hide(context);
                }
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Center(
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    const Text(
                      'Mark all as read',
                      style: TextStyle(
                        color: AppTheme.onboardingActiveNavy,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Montserrat',
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      drawer: userRole != null
          ? Drawer(
              elevation: 0,
              child: SafeArea(
                child: RoleSidebar(
                  role: userRole,
                  selectedIndex: -1, // No specific tab for notifications
                  edgeToEdge: true,
                  onSelectIndex: (i) => RoleNavigationManager.navigateToScreen(
                    context,
                    userRole,
                    i,
                  ),
                  onProfileTap: () => RoleNavigationManager.navigateToProfile(
                    context,
                    userRole,
                  ),
                  onSignOut: () => AuthUtils.handleLogoutFromContext(context),
                ),
              ),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: SearchMenuBar(
              controller: _searchController,
              hintText: 'Search Notifications',
              showMenuIcon: true,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: notificationsAsync.when(
              data: (response) {
                final allNotifications = response.notifications;

                final filteredList = allNotifications.where((apiNotification) {
                  return apiNotification.title.toLowerCase().contains(
                        _searchQuery,
                      ) ||
                      apiNotification.message.toLowerCase().contains(
                        _searchQuery,
                      ) ||
                      apiNotification.type.toLowerCase().contains(_searchQuery);
                }).toList();

                if (filteredList.isEmpty) return _buildEmptyState();

                return ListView.builder(
                  itemCount: filteredList.length,
                  itemBuilder: (context, index) {
                    final apiNotification = filteredList[index];
                    final notification = NotificationItem(
                      id: apiNotification.id.toString(),
                      type: apiNotification.type.isNotEmpty
                          ? apiNotification.type
                          : 'general',
                      title: apiNotification.title,
                      message: apiNotification.message,
                      icon: Icons.notifications,
                      timestamp:
                          DateTime.tryParse(apiNotification.createdAt) ??
                          DateTime.now(),
                      isRead: apiNotification.isRead == 1,
                      referenceType: apiNotification.referenceType,
                      referenceId: apiNotification.referenceId.toString(),
                    );
                    return _buildNotificationItem(notification);
                  },
                );
              },
              loading: () => _buildShimmerList(),
              error: (error, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.red,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load notifications:\n$error',
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: () => ref.refresh(notificationsProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerList() {
    return ListView.builder(
      itemCount: 6,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            gradient: AppTheme.userCardGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [AppTheme.userCardShadow],
            border: Border.all(color: Colors.white, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Shimmer.fromColors(
                  baseColor: Colors.white.withValues(alpha: 0.5),
                  highlightColor: Colors.white,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Shimmer.fromColors(
                              baseColor: Colors.white.withValues(alpha: 0.5),
                              highlightColor: Colors.white,
                              child: Container(height: 16, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Shimmer.fromColors(
                            baseColor: Colors.white.withValues(alpha: 0.5),
                            highlightColor: Colors.white,
                            child: Container(
                              width: 40,
                              height: 12,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Shimmer.fromColors(
                        baseColor: Colors.white.withValues(alpha: 0.5),
                        highlightColor: Colors.white,
                        child: Container(
                          width: double.infinity,
                          height: 14,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Shimmer.fromColors(
                        baseColor: Colors.white.withValues(alpha: 0.5),
                        highlightColor: Colors.white,
                        child: Container(
                          width: 200,
                          height: 14,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Shimmer.fromColors(
                            baseColor: Colors.white.withValues(alpha: 0.5),
                            highlightColor: Colors.white,
                            child: Container(
                              width: 60,
                              height: 24, // Matches badge padding
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                          Shimmer.fromColors(
                            baseColor: Colors.white.withValues(alpha: 0.5),
                            highlightColor: Colors.white,
                            child: Container(
                              width: 80,
                              height: 14,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_none, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No notifications',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You\'re all caught up!',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  bool _isNavigating = false;

  Future<void> _handleNotificationTap(NotificationItem notification) async {
    if (_isNavigating) return;
    if (!notification.isRead) {
      final id = int.tryParse(notification.id);
      if (id != null) {
        ref.read(notificationsProvider.notifier).markAsRead(id);
      }
    }

    final refType = (notification.referenceType ?? '').trim().toLowerCase();
    final notifType = notification.type.trim().toLowerCase();

    if (refType == 'booking') {
      if (notification.referenceId == null ||
          notification.referenceId!.trim().isEmpty) {
        _isNavigating = false;
        return;
      }
      await _navigateToBookingDetails(notification.referenceId!);
      return;
    }

    if (refType == 'subscription' ||
        refType == 'transaction' ||
        notifType.contains('subscription') ||
        notifType.contains('transaction')) {
      _navigateToTransactions(
        referenceId: notification.referenceId,
        referenceType: refType.isNotEmpty ? refType : 'subscription',
      );
      return;
    }

    _isNavigating = false;
  }

  void _navigateToTransactions({
    String? referenceId,
    String? referenceType,
  }) {
    final userRole = ref.read(authStateProvider).user?.role?.toUserRole();
    _isNavigating = false;
    if (userRole == null || !mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CommonTransactionsPage(
          role: userRole,
          referenceId: referenceId,
          referenceType: referenceType,
          isNavigate: true,
        ),
      ),
    );
  }

  Future<void> _navigateToBookingDetails(String referenceId) async {
    _isNavigating = true;
    bool dialogPopped = false;
    
    // Show loading indicator
    AppLoader.show(context);
    
    try {
      debugPrint('--- Fetching Booking List ---');
      final bookingId = referenceId;
      
      // Wait briefly for dialog to push before we do fast API calls
      await Future.delayed(const Duration(milliseconds: 100));

      final repository = ref.read(bookingRepositoryProvider);
      
      debugPrint('Reading current bookings (upcoming)...');
      final currentResponse = await repository.fetchPaginatedBookings(
        page: 1,
        perPage: 50,
        eventTime: 'upcoming',
        bookingType: 'my_bookings',
      );
      
      if (dialogPopped) return; // Stop if cancelled

      debugPrint('Reading history bookings (past)...');
      final historyResponse = await repository.fetchPaginatedBookings(
        page: 1,
        perPage: 50,
        eventTime: 'past',
        bookingType: 'my_bookings',
      );
      
      if (dialogPopped) return; // Stop if cancelled

      final allBookings = [...currentResponse.data, ...historyResponse.data];
      
      debugPrint('Total bookings fetched: ${allBookings.length}');
      // Find matching booking
      final booking = allBookings.where((b) => b.bookingId.toString() == bookingId).firstOrNull;

      if (booking == null) {
        throw Exception('Booking details not found');
      }

      debugPrint('Booking found! Getting user role...');
      final userRole = ref.read(authStateProvider).user?.role?.toUserRole();
      
      if (dialogPopped) return; // Stop if cancelled

      // Hide loading
      if (mounted) {
        debugPrint('Popping dialog...');
        dialogPopped = true;
        _isNavigating = false;
        AppLoader.hide(context);
      }

      // Navigate to view booking screen
      if (mounted) {
        debugPrint('Pushing ViewBookingScreen...');
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ViewBookingScreen(booking: booking, role: userRole),
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('--- Exception caught: $e ---');
      debugPrint('Stack: $stackTrace');
      
      if (dialogPopped) return; // Stop if cancelled
      
      // Hide loading on error
      if (mounted) {
        debugPrint('Popping dialog in catch...');
        dialogPopped = true;
        _isNavigating = false;
        AppLoader.hide(context);
        
        String errorMessage = e.toString().replaceAll('Exception: ', '');
        if (errorMessage.contains('Failed to load booking: ')) {
           // just in case it already has it
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              errorMessage,
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppTheme.onboardingActiveNavy,
          ),
         );
      } else {
        debugPrint('Not mounted in catch block, could not pop dialog!');
      }
    }
  }

  Widget _buildNotificationItem(NotificationItem notification) {
    final theme = Theme.of(context);
    final isRead = notification.isRead;
    final isCancelled = notification.type == 'booking_cancelled';

    // Badge styling
    final badgeText = notification.type
        .toUpperCase()
        .replaceAll('BOOKING_', '')
        .replaceAll('_', ' ');
    final badgeBgColor = isCancelled
        ? const Color(0xFFFDE8E8)
        : AppTheme.onboardingActiveNavy.withValues(alpha: 0.1);
    final badgeTextColor = isCancelled
        ? const Color(0xFFD32F2F)
        : AppTheme.onboardingActiveNavy;

    // Icon styling
    final iconData = isCancelled ? Icons.cancel_outlined : notification.icon;
    final iconBgColor = isCancelled
        ? const Color(0xFFFDE8E8)
        : (isRead
              ? Colors.grey.shade100
              : AppTheme.onboardingActiveNavy.withValues(alpha: 0.1));
    final iconColor = isCancelled
        ? const Color(0xFFD32F2F)
        : AppTheme.onboardingActiveNavy;

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        // TODO: Call API to delete notification
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppTheme.error,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: AppTheme.userCardGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [AppTheme.userCardShadow],
          border: Border.all(color: Colors.white, width: 1.5),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _handleNotificationTap(notification),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(iconData, color: iconColor, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                notification.title,
                                style: TextStyle(
                                  fontWeight: isRead
                                      ? FontWeight.w600
                                      : FontWeight.bold,
                                  fontSize: 16,
                                  color: AppTheme.onboardingTextPrimary,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatTime(notification.timestamp),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.onboardingTextSecondary,
                                fontWeight: isRead
                                    ? FontWeight.normal
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          notification.message,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppTheme.onboardingTextPrimary.withValues(
                              alpha: 0.8,
                            ),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBgColor,
                                  borderRadius: BorderRadius.circular(
                                    20,
                                  ), // Pill badge
                                ),
                                child: Text(
                                  badgeText,
                                  softWrap: true,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                    color: badgeTextColor,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _handleNotificationTap(notification),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'View Details',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.onboardingActiveNavy,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_forward,
                                    size: 14,
                                    color: AppTheme.onboardingActiveNavy,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!isRead) ...[
                    const SizedBox(width: 8),
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppTheme.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

class NotificationItem {
  final String id;
  final String type;
  final String title;
  final String message;
  final IconData icon;
  final DateTime timestamp;
  final bool isRead;
  final Map<String, dynamic>? data;
  final String? referenceType;
  final String? referenceId;

  const NotificationItem({
    required this.id,
    this.type = 'general',
    required this.title,
    required this.message,
    required this.icon,
    required this.timestamp,
    this.isRead = false,
    this.data,
    this.referenceType,
    this.referenceId,
  });
}

// Predefined notification types
class NotificationTypes {
  static NotificationItem booking({
    required String id,
    required String title,
    required String message,
    required DateTime timestamp,
    bool isRead = false,
  }) {
    return NotificationItem(
      id: id,
      title: title,
      message: message,
      icon: Icons.calendar_today,
      timestamp: timestamp,
      isRead: isRead,
    );
  }

  static NotificationItem payment({
    required String id,
    required String title,
    required String message,
    required DateTime timestamp,
    bool isRead = false,
  }) {
    return NotificationItem(
      id: id,
      title: title,
      message: message,
      icon: Icons.payment,
      timestamp: timestamp,
      isRead: isRead,
    );
  }

  static NotificationItem event({
    required String id,
    required String title,
    required String message,
    required DateTime timestamp,
    bool isRead = false,
  }) {
    return NotificationItem(
      id: id,
      title: title,
      message: message,
      icon: Icons.event,
      timestamp: timestamp,
      isRead: isRead,
    );
  }

  static NotificationItem system({
    required String id,
    required String title,
    required String message,
    required DateTime timestamp,
    bool isRead = false,
  }) {
    return NotificationItem(
      id: id,
      title: title,
      message: message,
      icon: Icons.info,
      timestamp: timestamp,
      isRead: isRead,
    );
  }

  static NotificationItem warning({
    required String id,
    required String title,
    required String message,
    required DateTime timestamp,
    bool isRead = false,
  }) {
    return NotificationItem(
      id: id,
      title: title,
      message: message,
      icon: Icons.warning,
      timestamp: timestamp,
      isRead: isRead,
    );
  }
}

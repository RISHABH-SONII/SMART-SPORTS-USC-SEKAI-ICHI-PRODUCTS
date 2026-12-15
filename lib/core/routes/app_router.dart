import 'package:flutter/material.dart';
import '../../bookings/screens/view_booking_screen.dart';
import '../../clubs/screens/club_detail_screen.dart';
import '../../courts/screens/courts_list_page.dart';

/// Centralized dynamic route generator for named routes and deep links with parameters/IDs.
///
/// Supported dynamic routes:
/// - `/club/:id` or `/clubs/:id` -> ClubDetailScreen(clubId: id)
///
/// Ready for future detail screens:
/// - `/booking/:id` -> Booking Details Screen
/// - `/court/:id`   -> Court Details Screen
/// - `/event/:id`   -> Event Details Screen
/// - `/user/:id`    -> User Profile Screen
class AppRouter {
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    final routeName = settings.name;
    if (routeName == null || routeName.isEmpty) return null;

    final uri = Uri.tryParse(routeName);
    if (uri == null) return null;

    final segments = uri.pathSegments;
    if (segments.isEmpty) return null;

    final resource = segments[0].toLowerCase();

    // Extract dynamic ID from path segment (e.g. /club/12 -> 12) or query params (?id=12)
    String? idStr;
    if (segments.length >= 2) {
      if (resource == 'club' && segments[1].toLowerCase() == 'my-courts') {
        String? branchName;
        if (segments.length >= 4) {
          branchName = Uri.decodeComponent(segments[3]);
        }
        return MaterialPageRoute(
          builder: (_) => CourtsListPage(initialBranchName: branchName),
          settings: settings,
        );
      }
      
      // Handle /clubs/info/:id
      if ((resource == 'club' || resource == 'clubs') && 
          segments[1].toLowerCase() == 'info' && 
          segments.length >= 3) {
        idStr = segments[2];
      } else {
        idStr = segments[1];
      }
    }
    idStr ??= uri.queryParameters['id'] ??
        uri.queryParameters['${resource}_id'] ??
        uri.queryParameters['${resource}Id'];

    final numericId = int.tryParse(idStr ?? '');

    debugPrint('🚦 [AppRouter] Route: $routeName, Resource: $resource, ID: $idStr ($numericId)');

    switch (resource) {
      // ─── 1. Club Details (/club/:id, /clubs/:id) ───────────────────────────
      case 'club':
      case 'clubs':
      case 'club-details':
      case 'club-detail':
        if (numericId != null) {
          final incomingUrl = routeName.startsWith('http') ? routeName : null;
          return MaterialPageRoute(
            builder: (_) => ClubDetailScreen(clubId: numericId, shareUrl: incomingUrl),
            settings: settings,
          );
        }
        break;

      // ─── 2. Booking Details (/booking/:id, /bookings/:id) ──────────────────
      case 'booking':
      case 'bookings':
      case 'booking-details':
        if (numericId != null) {
          return MaterialPageRoute(
            builder: (_) => ViewBookingScreen(
              bookingId: numericId,
              isFromDeepLink: true,
            ),
            settings: settings,
          );
        }
        break;

      // ─── 3. Courts Screen (/courts, /court, /club-courts) ──────────────────
      case 'court':
      case 'courts':
      case 'club-courts':
        return MaterialPageRoute(
          builder: (_) => const CourtsListPage(),
          settings: settings,
        );

      // ─── 4. Event Details (/event/:id, /events/:id) ────────────────────────
      // TODO: Connect target Event Detail screen when implemented
      // case 'event':
      // case 'events':
      // case 'event-details':
      //   if (numericId != null) {
      //     return MaterialPageRoute(
      //       builder: (_) => EventDetailScreen(eventId: numericId),
      //       settings: settings,
      //     );
      //   }
      //   break;

      // ─── 5. User Details (/user/:id, /users/:id) ───────────────────────────
      // TODO: Connect target User Profile screen when implemented
      // case 'user':
      // case 'users':
      // case 'user-details':
      //   if (numericId != null) {
      //     return MaterialPageRoute(
      //       builder: (_) => ViewUserScreen(userId: numericId),
      //       settings: settings,
      //     );
      //   }
      //   break;
    }

    return null;
  }
}

import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:smart_sports/bookings/screens/booking_management_screen.dart';
import 'package:smart_sports/bookings/services/reservation_timer_manager.dart';
import 'package:smart_sports/courts/screens/courts_list_page.dart';

import 'auth/providers/auth_provider.dart';
import 'auth/screens/auth_shell/auth_shell.dart';
import 'auth/screens/password/change_password_page.dart';
import 'auth/screens/password/forgot_password_page.dart';
import 'auth/screens/password/reset_password_page.dart';
import 'auth/screens/splash_screen.dart';
import 'bookings/models/booking_model.dart';
import 'bookings/screens/view_booking_screen.dart';
import 'core/routes/app_router.dart';
import 'core/services/deep_link_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/payment_settings_service.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'onboarding/screens/onboarding_screen.dart';
import 'role_specific/club/screens/bookings/club_bookings_page.dart';
import 'role_specific/club/screens/clubs/clubs_page.dart';
import 'role_specific/club/screens/events/club_events_page.dart';
import 'role_specific/club/screens/referrals/club_referrals_page.dart';
import 'role_specific/club/screens/referrals/demo_referrals_screen.dart';
import 'role_specific/club/screens/transactions/club_transactions_page.dart';
import 'role_specific/club/screens/users/club_users_page.dart' as club;
import 'role_specific/club/screens/users/demo_users_screen.dart';
import 'role_specific/coach/screens/users/coach_users_page.dart' as coach;
import 'role_specific/merchandiser/screens/users/merchandiser_users_page.dart';
import 'shared/screens/notification_page.dart';

// Global navigator key to allow navigation from outside the widget tree or root widget
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Global scaffold messenger key for showing snackbars from outside the widget tree
final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
  } catch (e) {
    debugPrint('WidgetsFlutterBinding already initialized: $e');
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  // Print Android Device ID on startup if running on Android
  if (!kIsWeb && Platform.isAndroid) {
    final StorageService storageService = StorageService();
    try {
      final deviceInfo = DeviceInfoPlugin();
      final androidInfo = await deviceInfo.androidInfo;
      final androidId = androidInfo.id;
      storageService.saveString("AndroidId", androidId);
      print('\n==================================================');
      print('📱 [ANDROID DEVICE ID] SUCCESS');
      final String id = await storageService.getString("AndroidId") ?? "";
      print('ID: $id');
      print('==================================================\n');
      debugPrint('\n==================================================');
      debugPrint('📱 [ANDROID DEVICE ID] SUCCESS');
      debugPrint('ID: $id');
      debugPrint('==================================================\n');
    } catch (e) {
      print('❌ Error retrieving Android Device ID: $e');
      debugPrint('❌ Error retrieving Android Device ID: $e');
    }
  }

  // Initialize Push Notification Service
  await NotificationService().initialize();

  // Initialize Deep Link Service
  await DeepLinkService().initialize();

  // Required for google_maps_flutter 2.14+ on Android — initialises the TLHC
  // renderer (falls back gracefully to AndroidView on API < 28).
  final mapsImpl = GoogleMapsFlutterPlatform.instance;
  if (mapsImpl is GoogleMapsFlutterAndroid) {
    try {
      await mapsImpl.initializeWithRenderer(AndroidMapRenderer.latest);
    } catch (e) {
      debugPrint('Google Maps renderer already initialized: $e');
    }
  }

  // Log full error + stack trace so LateInitializationError etc. show in console
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('═══ FlutterError.onError ═══');
    debugPrint(details.exception.toString());
    debugPrint(details.stack?.toString() ?? '');
    debugPrint('═══════════════════════════');
  };

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  // How long the app must be backgrounded before we re-validate the session on resume.
  static const int _backgroundThresholdMinutes = 30;
  static const String _bgTimestampKey = 'bg_paused_at';

  final _storageService = StorageService();

  // Set to true when a resume-triggered session check is in flight.
  // Allows the ref.listen guard to show an expiry message instead of
  // silently redirecting (which would look like a bug to the user).
  bool _pendingSessionExpiryMessage = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Free any slots reserved before the app crashed or was killed
    ReservationTimerManager().checkAndReleasePendingReservations();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if (lifecycleState == AppLifecycleState.paused) {
      _onAppPaused();
    } else if (lifecycleState == AppLifecycleState.resumed) {
      _onAppResumed();
    } else if (lifecycleState == AppLifecycleState.detached) {
      _onAppDetached();
    }
  }

  void _onAppDetached() {
    ReservationTimerManager().releaseAllOnAppTermination();
  }

  /// Records the time the app went to background.
  Future<void> _onAppPaused() async {
    await _storageService.saveInt(_bgTimestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// On resume, checks if enough time passed to warrant a session validation.
  /// If the token is expired the existing authStatusStream → main guard flow
  /// handles the redirect; we just add the expiry snackbar on top of that.
  Future<void> _onAppResumed() async {
    // Check if any reservation expired while the app was suspended in background
    ReservationTimerManager().checkExpiredActiveReservations();

    if (!mounted) return;

    // Only validate if the user is currently logged in.
    if (!ref.read(authStateProvider).isAuthenticated) return;

    final pausedAt = await _storageService.getInt(_bgTimestampKey);
    if (pausedAt == null) return;

    // Clear the stored timestamp — we only need it once per resume.
    await _storageService.remove(_bgTimestampKey);

    final elapsedMs = DateTime.now().millisecondsSinceEpoch - pausedAt;
    final thresholdMs = _backgroundThresholdMinutes * 60 * 1000;
    if (elapsedMs < thresholdMs) return;

    if (!mounted) return;

    // Flag before calling so the ref.listen callback can read it
    // synchronously when the auth state transitions.
    _pendingSessionExpiryMessage = true;
    await ref.read(authStateProvider.notifier).validateSession();

    // If the session was still valid, reset the flag — no message needed.
    if (mounted && ref.read(authStateProvider).isAuthenticated) {
      _pendingSessionExpiryMessage = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Pre-fetch payment settings only after the user is authenticated.
    // Fetching before auth causes the provider to fail (requiresAuth: true),
    // which leaves it in AsyncError — and that error state is then shown in
    // PaymentMethodPage on first open. By gating on auth we ensure the fetch
    // only runs when valid credentials are present.
    final auth = ref.watch(authStateProvider);
    if (auth.isAuthenticated) {
      ref.watch(paymentSettingsServiceProvider);
    }

    // Listen for auth state changes to handle global logout (force-logout / session expiry).
    // Guard: only act on a clean unauthenticated state — NOT on the transient loading
    // state that fires at the start of signIn(), and NOT on sign-in error states.
    // Without these guards a mid-registration user whose auth state is `authenticated`
    // would trigger this listener the moment signIn() sets state to `loading`,
    // causing pushNamedAndRemoveUntil('/auth') to blow away the navigation stack.
    ref.listen(authStateProvider, (previous, next) {
      if (previous?.isAuthenticated == true &&
          !next.isAuthenticated &&
          !next.isLoading &&
          !next.hasError) {
        final showExpiry = _pendingSessionExpiryMessage;
        if (_pendingSessionExpiryMessage) _pendingSessionExpiryMessage = false;

        // Defer navigation to after the current build frame — calling the
        // navigator synchronously here fires while the Navigator is rebuilding,
        // which triggers the _debugLocked assertion.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          navigatorKey.currentState?.pushNamedAndRemoveUntil('/auth', (route) => false);

          if (showExpiry) {
            scaffoldMessengerKey.currentState?.showSnackBar(
              const SnackBar(
                content: Text('Your session has expired. Please sign in again.'),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 4),
              ),
            );
          }
        });
      }
    });
    // designSize:  Size(MediaQuery.of(context).size.width,
    //   MediaQuery.of(context).size.height,),

    return ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) => GestureDetector(
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
        },
        behavior: HitTestBehavior.translucent,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          scaffoldMessengerKey: scaffoldMessengerKey,
          navigatorObservers: [DismissKeyboardNavigationObserver()],
          builder: (context, navChild) {
            return GestureDetector(
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
              },
              behavior: HitTestBehavior.translucent,
              child: navChild ?? const SizedBox.shrink(),
            );
          },
          title: 'Universal Sport Connect (USC)',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.theme,
          home: const SplashScreen(),
          routes: {
            '/onboarding': (_) => const OnboardingScreen(initialCategoryIndex: 1),
            '/auth': (_) => const AuthShell(),
            '/forgot': (_) => const ForgotPasswordPage(),
            '/reset': (_) => const ResetPasswordPage(),
            '/change': (_) => const ChangePasswordPage(),
            '/bookings': (_) => const BookingManagementScreen(),
            '/club-users': (_) => const club.ClubUsersPage(),
            '/demo-users': (_) => const DemoUsersScreen(),
            '/corporate-users': (_) => const club.ClubUsersPage(),
            '/coach-users': (_) => const coach.CoachUsersPage(),
            '/merchandiser-users': (_) => const MerchandiserUsersPage(),
            '/club-referrals': (_) => const ClubReferralsPage(),
            '/demo-referrals': (_) => const DemoReferralsScreen(),

            '/club-transactions': (_) => const ClubTransactionsPage(),
            '/club-courts': (_) => const CourtsListPage(),
            '/club-clubs': (_) => const ClubsPage(),
            '/club-bookings': (_) => const ClubBookingsPage(),
            '/club-events': (_) => const ClubEventsPage(),
            '/club-sponsorships': (_) => const _PlaceholderPage(title: 'Sponsorships'),
            '/notifications': (_) => const NotificationPage(),
            '/view-booking-screen': (_) =>   ViewBookingScreen(booking:   BookingModel(
              bookingId: 101,
              clubRating: 4.5,
              bookingAs: 'Player',
              requestStatus: BookingRequestStatus.pending,
              cancelledAt: null,
              club: ClubInfo(name: '', id: 0, ratingSummary: RatingSummary(), address: ClubAddress(line1: '', line2: '', city: '', state: '', zip: ''),),
              sportType: SportTypeInfo(name: ''),
              coachCount: 0,
              coaches: [],
              playerCount: 0,
              players: [],
              reservedBy: ReservedByInfo(name: '', companyName: '', email: ''),
              bookingSchedule: [],
            ),),
          },
          onGenerateRoute: AppRouter.onGenerateRoute,
        ),
      ),
    );
  }
}

/// Navigator observer that automatically closes soft keyboard on any route transition (push, pop, replace, remove).
class DismissKeyboardNavigationObserver extends NavigatorObserver {
  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _dismissKeyboard();
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _dismissKeyboard();
    super.didPop(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _dismissKeyboard();
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _dismissKeyboard();
    super.didRemove(route, previousRoute);
  }
}

class _PlaceholderPage extends StatelessWidget {
  final String title;

  const _PlaceholderPage({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: const Color(0xFF1E40AF)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.construction, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              '$title Screen',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text('Coming Soon', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }
}

// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:smart_sports/role_specific/club/screens/courts/courts_list_page.dart';
// import 'core/theme/app_theme.dart';
// import 'core/services/payment_settings_service.dart';
// import 'core/providers/auth_provider.dart';
// import 'auth/screens/auth_shell.dart';
// import 'auth/screens/splash_screen.dart';
// import 'auth/screens/password/forgot_password_page.dart';
// import 'auth/screens/reset_password_page.dart';
// import 'auth/screens/password/change_password_page.dart';
// import 'bookings_module/screens/booking_management_screen.dart';
// import 'role_specific/club/screens/users/club_users_page.dart' as club;
// import 'role_specific/club/screens/users/demo_users_screen.dart';
// import 'role_specific/coach/screens/users/coach_users_page.dart' as coach;
// import 'role_specific/merchandiser/screens/users/merchandiser_users_page.dart';
// import 'role_specific/club/screens/referrals/club_referrals_page.dart';
// import 'role_specific/club/screens/referrals/demo_referrals_screen.dart';
// import 'role_specific/club/screens/dashboard/club_analytics_dashboard_page.dart';
// import 'role_specific/club/screens/transactions/club_transactions_page.dart';
// import 'role_specific/club/screens/courts/courts_page.dart';
// import 'role_specific/club/screens/bookings/club_bookings_page.dart';
// import 'role_specific/club/screens/events/club_events_page.dart';
// import 'role_specific/club/screens/clubs/clubs_page.dart';
//
// // Global navigator key to allow navigation from outside the widget tree or root widget
// final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
//
// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//
//   // Stripe is initialized dynamically in PaymentSettingsService
//
//   runApp(const ProviderScope(child: MyApp()));
// }
//
// class MyApp extends ConsumerWidget {
//   const MyApp({super.key});
//
//   // This widget is the root of your application.
//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     // Watch payment settings to trigger fetch on app start
//     // ignore: unused_local_variable
//     final paymentSettings = ref.watch(paymentSettingsServiceProvider);
//
//     // Listen for auth state changes to handle global logout
//     ref.listen(authStateProvider, (previous, next) {
//       if (previous?.isAuthenticated == true && !next.isAuthenticated) {
//         // User was logged out (e.g. session expired and refresh failed)
//         // Navigate to AuthShell and clear stack
//         navigatorKey.currentState?.pushNamedAndRemoveUntil(
//           '/auth',
//               (route) => false,
//         );
//       }
//     });
//
//     return MaterialApp(
//       navigatorKey: navigatorKey,
//       title: 'Universal Sport Connect (USC)',
//       debugShowCheckedModeBanner: false,
//       theme: AppTheme.theme,
//
//       home: Consumer(
//         builder: (context, ref, _) {
//           final auth = ref.watch(authStateProvider);
//
//           if (auth.isLoading) return const SplashScreen();
//
//           // ✅ if logged in, go directly to courts
//           if (auth.isAuthenticated) return const ClubCourtsPage();
//
//           return const AuthShell();
//         },
//       ),
//
//       routes: {
//         '/auth': (_) => const AuthShell(),
//         '/club-courts': (_) => const CourtsListPage(),
//         // ...rest
//       },
//     );
//
//   }
// }
//
// class _PlaceholderPage extends StatelessWidget {
//   final String title;
//
//   const _PlaceholderPage({required this.title});
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text(title),
//         backgroundColor: const Color(0xFF1E40AF),
//       ),
//       body: Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.construction, size: 64, color: Colors.grey[400]),
//             const SizedBox(height: 16),
//             Text(
//               '$title Screen',
//               style: const TextStyle(
//                 fontSize: 24,
//                 fontWeight: FontWeight.bold,
//                 color: Colors.grey,
//               ),
//             ),
//             const SizedBox(height: 8),
//             Text(
//               'Coming Soon',
//               style: TextStyle(fontSize: 16, color: Colors.grey[600]),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../routes/app_router.dart';
import '../../main.dart';
import 'storage_service.dart';

/// Deep Link Service to handle Custom Schemes and App Links / Universal Links.
/// 
/// Supported schemes:
/// - Custom Scheme: usc://, uscdev://, uscstaging://
/// - App Links (HTTPS): https://stg-sports-admin.sekai-ichi.com/..., https://sports-admin.sekai-ichi.com/...
class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  static const MethodChannel _nativeChannel = MethodChannel('com.courtreserve.sekai_ichi/deep_link');
  static const String _keyConsumedInitialLink = 'last_consumed_initial_deep_link';

  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  /// Holds a deep link received while app/splash screen is initializing.
  String? _pendingDeepLink;

  /// Flag indicating whether the initial Splash Screen navigation is complete.
  bool isSplashCompleted = false;

  /// Initialize deep link handling for both cold start and background/foreground states.
  Future<void> initialize() async {
    final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    try {
      // 1. Handle Cold Start (App launched via deep link)
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        if (isAndroid) {
          final lastConsumed = await StorageService().getString(_keyConsumedInitialLink);
          if (lastConsumed != initialUri.toString()) {
            debugPrint('🔗 [DEEP LINK] Cold Start Initial Link: $initialUri');
            await StorageService().saveString(_keyConsumedInitialLink, initialUri.toString());
            _handleDeepLink(initialUri);
          } else {
            debugPrint('ℹ️ [DEEP LINK] Initial Link $initialUri was already consumed in previous run/IDE Hot Restart. Skipping.');
          }
          _clearNativeIntent();
        } else {
          debugPrint('🔗 [DEEP LINK] Cold Start Initial Link: $initialUri');
          _handleDeepLink(initialUri);
        }
      }

      // 2. Handle Foreground & Background link events
      _linkSubscription = _appLinks.uriLinkStream.listen(
        (Uri uri) {
          debugPrint('🔗 [DEEP LINK] Received Stream Link: $uri');
          if (isAndroid) {
            // When a new stream link arrives, update the consumed link so future deep links work seamlessly
            StorageService().saveString(_keyConsumedInitialLink, uri.toString());
            _clearNativeIntent();
          }
          _handleDeepLink(uri);
        },
        onError: (err) {
          debugPrint('❌ [DEEP LINK] Error listening to link stream: $err');
        },
      );
    } catch (e) {
      debugPrint('❌ [DEEP LINK] Error initializing DeepLinkService: $e');
    }
  }

  /// Clears the native Android activity intent data so the link is consumed and won't re-fire on app restarts.
  Future<void> _clearNativeIntent() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _nativeChannel.invokeMethod('clearInitialIntent');
      debugPrint('🧹 [DEEP LINK] Native intent data cleared.');
    } catch (e) {
      debugPrint('⚠️ Could not clear native intent: $e');
    }
  }

  /// Marks initial Splash Screen navigation as complete and executes any pending deep link.
  void markSplashCompleted() {
    isSplashCompleted = true;
    checkAndNavigatePendingLink();
  }

  /// Triggers navigation for any pending deep link after initial splash/auth navigation completes.
  void checkAndNavigatePendingLink() {
    if (_pendingDeepLink != null) {
      final route = _pendingDeepLink!;
      _pendingDeepLink = null;
      debugPrint('🚀 [DEEP LINK] Navigating Pending Deep Link: $route');
      
      // Delay navigation slightly so the Splash Screen replacement transition 
      // finishes completely and doesn't cause a black screen / animation lockup.
      Future.delayed(const Duration(milliseconds: 500), () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _navigateToRoute(route);
        });
      });
    }
  }

  /// Parses incoming URI and resolves the intended app route.
  void _handleDeepLink(Uri uri) {
    debugPrint('🔗 Handling Deep Link -> Scheme: ${uri.scheme}, Host: ${uri.host}, Path: ${uri.path}, Params: ${uri.queryParameters}');

    // Resolve route path for both Custom Schemes (uscstaging://notifications -> host='notifications', usc://club/12 -> host='club', path='/12')
    // and HTTPS App Links (https://stg-sports-admin.sekai-ichi.com/club/12 -> path='/club/12')
    final isWebHost = uri.host.contains('.') || uri.host == 'localhost';
    String routePath = uri.path;

    if (!isWebHost && uri.host.isNotEmpty) {
      routePath = '/${uri.host}${uri.path}';
    } else if (routePath.isEmpty || routePath == '/') {
      if (uri.host.isNotEmpty) {
        routePath = '/${uri.host}';
      }
    }

    if (!routePath.startsWith('/')) {
      routePath = '/$routePath';
    }

    if (uri.hasQuery && !routePath.contains('?')) {
      routePath = '$routePath?${uri.query}';
    }

    debugPrint('🎯 Resolved Route Path: $routePath (Splash Completed: $isSplashCompleted)');

    if (!isSplashCompleted) {
      // Store link and wait until Splash Screen finishes its auth check & navigation
      _pendingDeepLink = routePath;
    } else {
      // App is already running (e.g. backgrounded). Give Android engine surface 300ms 
      // to attach & resume GPU frame before pushing the route to prevent black screens.
      Future.delayed(const Duration(milliseconds: 300), () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _navigateToRoute(routePath);
        });
      });
    }
  }

  /// Navigates to the target route using [navigatorKey].
  void _navigateToRoute(String routePath) {
    final navState = navigatorKey.currentState;
    if (navState == null) {
      debugPrint('⚠️ NavigatorState is null. Deep link navigation postponed.');
      return;
    }

    // 1. Check if the route is a dynamic parameterized route handled by AppRouter (e.g. /club/12, /booking/5)
    final dynamicRoute = AppRouter.onGenerateRoute(RouteSettings(name: routePath));
    if (dynamicRoute != null) {
      debugPrint('🚀 [DEEP LINK] Navigating via AppRouter: $routePath');
      navState.push(dynamicRoute);
      return;
    }

    // 2. Static route aliases
    final uri = Uri.tryParse(routePath);
    final cleanPath = uri != null && uri.path.isNotEmpty
        ? (uri.path.startsWith('/') ? uri.path : '/${uri.path}')
        : routePath.split('?').first;

    // Dynamic booking route handling
    final routeKey = cleanPath.startsWith('/booking/')
        ? '/booking'
        : cleanPath;

    if (kDebugMode) {
      print("deeplink-Url-----$cleanPath");
      print("deeplink-Route-----$routeKey");
    }

    switch (routeKey) {
      case '/booking':
      case '/bookings':
        navState.pushNamed('/view-booking-screen');
        break;
      case '/club-bookings':
        navState.pushNamed('/club-bookings');
        break;
      case '/notifications':
        navState.pushNamed('/notifications');
        break;
      case '/courts':
      case '/club-courts':
        navState.pushNamed('/club-courts');
        break;
      case '/events':
      case '/club-events':
        navState.pushNamed('/club-events');
        break;
      case '/clubs':
      case '/club-clubs':
        navState.pushNamed('/club-clubs');
        break;
      case '/club-users':
        navState.pushNamed('/club-users');
        break;
      case '/club-transactions':
        navState.pushNamed('/club-transactions');
        break;
      case '/club-referrals':
        navState.pushNamed('/club-referrals');
        break;
      case '/reset-password':
      case '/reset':
        navState.pushNamed('/reset');
        break;
      default:
        if (routePath.isNotEmpty && routePath != '/') {
          try {
            navState.pushNamed(routePath);
          } catch (e) {
            debugPrint('⚠️ Unhandled Deep Link Path: $routePath ($e)');
          }
        }
        break;
    }
  }

  /// Cancel stream subscription when service is disposed.
  void dispose() {
    _linkSubscription?.cancel();
  }
}

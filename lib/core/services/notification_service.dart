import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:smart_sports/auth/repository/auth_repository.dart';
import 'package:smart_sports/common/models/api_models.dart';
import 'package:smart_sports/core/services/storage_service.dart';

/// Top-level background message handler.
/// This must be a top-level function (not a class member) and annotated with @pragma('vm:entry-point').
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase for background handling if needed
  try {
    await Firebase.initializeApp();
    debugPrint("Handling a background message: ${message.messageId}");
  } catch (e) {
    debugPrint("Error initializing Firebase in background handler: $e");
  }
}

/// Service to handle Firebase Cloud Messaging (FCM) operations,
/// request permissions, and extract/log device tokens.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  late final FirebaseMessaging _fcm;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  /// Cache of the active FCM device token for in-app debug access
  static String? deviceToken;

  /// Initialize Push Notification Service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // 1. Initialize Firebase
      // Once you have client credentials, running `flutterfire configure` will generate
      // firebase_options.dart. You can then pass DefaultFirebaseOptions.currentPlatform here.
      await Firebase.initializeApp();
      _fcm = FirebaseMessaging.instance;
      print("🔔 Firebase successfully initialized.");
      debugPrint("🔔 Firebase successfully initialized.");

      // 2. Set the background messaging handler
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // 3. Configure iOS foreground presentation options (displays notifications natively when open)
      await _fcm.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // 4. Initialize Local Notifications for Android foreground display
      await _initializeLocalNotifications();

      // 5. Request permissions (crucial for iOS, also required for Android 13+)
      await requestPermissions();

      // 6. Retrieve and print FCM token (non-blocking retry on separate thread if null/delayed)
      _fetchTokenWithRetry();

      // 7. Setup token refresh listener
      _setupTokenRefreshListener();

      // 8. Setup foreground and click handlers
      _setupMessageHandlers();

      _isInitialized = true;
    } catch (e) {
      print("❌ Firebase Push Notification setup failed/skipped.");
      print("Details: $e");
      debugPrint("❌ Firebase Push Notification setup failed/skipped.");
      debugPrint("Details: $e");
      debugPrint(
        "Note: This is expected if Google Services configuration (google-services.json / GoogleService-Info.plist) is not yet added to the project.",
      );
    }
  }

  /// Initialize local notifications plugin for showing foreground banners
  Future<void> _initializeLocalNotifications() async {
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const DarwinInitializationSettings initializationSettingsDarwin =
          DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          );

      const InitializationSettings initializationSettings =
          InitializationSettings(
            android: initializationSettingsAndroid,
            iOS: initializationSettingsDarwin,
          );

      await _localNotifications.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint('Notification clicked: ${response.payload}');
        },
      );

      // Create Android Notification Channel
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'high_importance_channel', // id
        'High Importance Notifications', // name
        description:
            'This channel is used for important notifications.', // description
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);

      debugPrint("🔔 Local Notifications initialized and channel created.");
    } catch (e) {
      debugPrint("❌ Error initializing Local Notifications: $e");
    }
  }

  /// Request Notification Permissions
  Future<void> requestPermissions() async {
    try {
      NotificationSettings settings = await _fcm.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      print(
        '🔔 Notification permission status: ${settings.authorizationStatus}',
      );
      debugPrint(
        '🔔 Notification permission status: ${settings.authorizationStatus}',
      );
    } catch (e) {
      print('❌ Error requesting notification permissions: $e');
      debugPrint('❌ Error requesting notification permissions: $e');
    }
  }

  /// Non-blocking token fetch with retry logic
  void _fetchTokenWithRetry() {
    fetchAndLogDeviceToken().then((token) {
      if (token == null) {
        print('⏳ FCM token is null on first attempt. Retrying in 5 seconds...');
        Future.delayed(const Duration(seconds: 5), () {
          fetchAndLogDeviceToken();
        });
      }
    });
  }

  /// Fetch the FCM device token and print it to the console
  Future<String?> fetchAndLogDeviceToken() async {
    try {
      // On iOS, sometimes getAPNSToken() needs to be checked or fetched first
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        String? apnsToken = await _fcm.getAPNSToken();
        print('🍎 APNS Token: $apnsToken');
        debugPrint('🍎 APNS Token: $apnsToken');
      }

      String? token = await _fcm.getToken();
      deviceToken = token;
      if (token != null) {
        debugPrint('\n==================================================');
        debugPrint('📱 [FCM DEVICE TOKEN] SUCCESS');
        debugPrint('TOKEN: $token');
        debugPrint('==================================================\n');
        return token;
      } else {
        debugPrint('⚠️ FCM Token is null.');
      }
    } catch (e) {
      debugPrint('❌ Error retrieving FCM Device Token: $e');
    }
    return null;
  }

  /// Listen for FCM Token refreshes
  void _setupTokenRefreshListener() {
    _fcm.onTokenRefresh.listen((newToken) async {
      deviceToken = newToken;
      print('\n==================================================');
      print('🔄 [FCM TOKEN REFRESHED] SUCCESS');
      print('TOKEN: $newToken');
      print('==================================================\n');
      debugPrint('🔄 FCM Token Refreshed: $newToken');

      try {
        final userIdStr = await StorageService().getString('user_id');
        if (userIdStr != null && userIdStr.isNotEmpty) {
          final userId = int.tryParse(userIdStr);
          if (userId != null) {
            final deviceInfo = DeviceInfoPlugin();
            String deviceId = 'unknown_device';
            if (Platform.isAndroid) {
              final androidInfo = await deviceInfo.androidInfo;
              deviceId = androidInfo.id;
            } else if (Platform.isIOS) {
              final iosInfo = await deviceInfo.iosInfo;
              deviceId = iosInfo.identifierForVendor ?? 'ios_device';
            }

            final request = StoreFCMRequest(
              userId: userId.toString(),
              deviceId: deviceId,
              fcmToken: newToken,
            );
            await AuthRepository().storeFCM(request);
            print('🔔 Refreshed FCM token successfully synced to backend.');
          }
        }
      } catch (e) {
        print('❌ Failed to sync refreshed FCM token: $e');
      }
    });
  }

  /// Setup foreground, background-click, and terminated-click message handlers
  void _setupMessageHandlers() {
    // 1. Foreground messaging
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('📩 Received a foreground message:');
      debugPrint('Title: ${message.notification?.title}');
      debugPrint('Body: ${message.notification?.body}');
      debugPrint('Data: ${message.data}');

      final notification = message.notification;
      final android = message.notification?.android;

      // Show native system tray notification on Android when app is in foreground
      if (notification != null &&
          defaultTargetPlatform == TargetPlatform.android) {
        _localNotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'high_importance_channel',
              'High Importance Notifications',
              channelDescription:
                  'This channel is used for important notifications.',
              importance: Importance.max,
              priority: Priority.high,
              icon:
                  (android?.smallIcon != null &&
                      android!.smallIcon != 'default')
                  ? android.smallIcon
                  : '@mipmap/ic_launcher',
              color: const Color(0xFFE53935),
              playSound: true,
              enableVibration: true,
            ),
          ),
          payload: message.data.toString(),
        );
      }
    });

    // 2. Background messaging click (App in background but running)
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('🎯 App opened via notification (from background):');
      debugPrint('Title: ${message.notification?.title}');
      debugPrint('Data: ${message.data}');
      // TODO: Handle navigation based on notification data
    });

    // 3. Terminated state click (App was completely closed)
    _fcm.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        debugPrint('🎯 App launched from terminated state via notification:');
        debugPrint('Title: ${message.notification?.title}');
        debugPrint('Data: ${message.data}');
        // TODO: Handle navigation based on notification data
      }
    });
  }
}

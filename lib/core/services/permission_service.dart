import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:smart_sports/core/services/map_service.dart';
import 'package:smart_sports/core/services/notification_service.dart';

/// PermissionService coordinates requesting and checking all required permissions on app startup
/// to avoid multiple prompt interruptions across the app screens.
class PermissionService {
  static final PermissionService _instance = PermissionService._internal();
  factory PermissionService() => _instance;
  PermissionService._internal();

  /// Requests all core app permissions sequentially on app start.
  Future<void> requestAppPermissions() async {
    // 1. Request location permissions
    try {
      final mapService = MapService();
      final permission = await mapService.checkLocationPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        await mapService.requestLocationPermission();
      }
    } catch (e) {
      debugPrint('PermissionService: Error requesting location permission: $e');
    }

    // 2. Request notification permissions
    try {
      await NotificationService().requestPermissions();
    } catch (e) {
      debugPrint('PermissionService: Error requesting notification permission: $e');
    }
  }

  /// Checks if location permission is granted
  Future<bool> hasLocationPermission() async {
    try {
      final permission = await MapService().checkLocationPermission();
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }
}

/// Provider for PermissionService
final permissionServiceProvider = Provider<PermissionService>((ref) => PermissionService());

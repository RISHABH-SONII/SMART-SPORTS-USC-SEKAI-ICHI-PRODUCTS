import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class VersionMigrationService {
  static const String _lastVersionKey = 'app_last_version';

  /// Checks if the app version has changed since the last run.
  /// If changed, it clears SharedPreferences handling a "fresh start".
  /// Returns existing version if migration occurred, or null if no migration needed.
  static Future<void> checkAndResetIfNeeded() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final packageInfo = await PackageInfo.fromPlatform();

      // Use version + build number for unique identification
      // e.g., "1.0.0+1"
      final currentVersion =
          '${packageInfo.version}+${packageInfo.buildNumber}';
      final lastVersion = prefs.getString(_lastVersionKey);

      if (lastVersion == null || lastVersion != currentVersion) {
        debugPrint(
          'Version change detected: $lastVersion -> $currentVersion. Clearing cache...',
        );

        // Clear all preferences
        await prefs.clear();

        // Re-save the current version so we don't clear again on next launch
        // We must fetch the instance again or just use the same one, but
        // after clear() checking if the instance is still valid for writes.
        // Usually, the same instance works.
        await prefs.setString(_lastVersionKey, currentVersion);

        debugPrint('Cache cleared. App set to version $currentVersion');
      } else {
        debugPrint('App version matches ($currentVersion). No cleanup needed.');
      }
    } catch (e) {
      debugPrint('Error during version migration detected: $e');
      // In case of error, we might choose to do nothing to avoid loop crashes
    }
  }
}

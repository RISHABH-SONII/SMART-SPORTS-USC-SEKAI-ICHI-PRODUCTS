import 'package:package_info_plus/package_info_plus.dart';

/// App version string (e.g. "1.0.0" or "1.0.0+17") for display.
class AppVersion {
  static Future<String> get displayString async {
    final info = await PackageInfo.fromPlatform();
    return '${info.version}+${info.buildNumber}';
  }

  /// Version only (e.g. "1.0.0"), no build number.
  static Future<String> get versionOnly async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }
}

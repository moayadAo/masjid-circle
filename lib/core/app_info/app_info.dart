import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Version and platform, sent with every request.
///
/// The server answers old versions (no `X-App-Version`) with the old error
/// format, so [version] must never be empty.
class AppInfo {
  const AppInfo._();

  static String _version = 'unknown';
  static String _release = 'unknown';
  static String? _build;

  static String get version => _version;

  /// [version] in its two parts: `1.12.0` and `11`.
  static String get release => _release;
  static String? get build => _build;

  static String get platform => switch (defaultTargetPlatform) {
    TargetPlatform.iOS => 'ios',
    _ => 'android',
  };

  static Future<void> init() async {
    try {
      final info = await PackageInfo.fromPlatform();
      _release = info.version;
      _build = info.buildNumber.isEmpty ? null : info.buildNumber;
      _version = info.buildNumber.isEmpty
          ? info.version
          : '${info.version}+${info.buildNumber}';
    } catch (e) {
      debugPrint('App version unavailable: $e');
    }
  }
}

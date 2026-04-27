import 'dart:io';

class ApiConfig {
  /// Base URL for the API server.
  /// Uses 10.0.2.2 for Android emulator (maps to host machine's localhost),
  /// and localhost for other platforms (web, iOS simulator, desktop).
  static String get baseUrl {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  /// Fix URLs stored in database that contain http://localhost:3000
  /// so they work correctly on Android emulator.
  static String fixUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    return url.replaceAll('http://localhost:3000', baseUrl);
  }
}

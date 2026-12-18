import 'package:flutter/foundation.dart' show kReleaseMode;

/// Build-time settings. Change the base URL without editing code:
///   development: flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8090
///   release:     flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
class AppConfig {
  AppConfig._();

  /// Default is the Android emulator's address for the host computer. It is
  /// only meant for development: release builds must pass an https address.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8090',
  );

  /// Why this build cannot start, or null when the settings are fine.
  /// A release build must talk to the server over https.
  static String? get problem => problemFor(
    baseUrl: apiBaseUrl,
    isRelease: kReleaseMode,
  );

  /// The same check with its inputs spelled out, so it can be tested.
  static String? problemFor({required String baseUrl, required bool isRelease}) {
    if (isRelease && !baseUrl.startsWith('https://')) {
      return 'This build has no secure server address. Rebuild it with '
          '--dart-define=API_BASE_URL=https://your-server.';
    }
    return null;
  }
}

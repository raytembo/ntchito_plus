/// Build-time settings. Change the base URL without editing code:
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8090
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConfig {
  AppConfig._();

  static const _override = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && Platform.isAndroid) return 'http://10.0.2.2:8090';
    return 'http://localhost:8090'; // iOS simulator, macOS, web
  }
}

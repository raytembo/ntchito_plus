/// Build-time settings. Change the base URL without editing code:
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8090
class AppConfig {
  AppConfig._();

  /// Default is the Android emulator's address for the host computer.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8090',
  );
}

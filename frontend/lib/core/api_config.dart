/// Base URL for the Laravel API.
///
/// Override at build/run time:
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
///
/// Android emulators cannot reach the host machine through 127.0.0.1, hence
/// the documented 10.0.2.2 override. iOS simulators, desktop, and web use the
/// localhost default.
abstract final class ApiConfig {
  static const String _configured = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl =>
      _configured.isNotEmpty ? _configured : 'http://127.0.0.1:8000/api/v1';
}

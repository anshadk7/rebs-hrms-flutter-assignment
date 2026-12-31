class AppConstants {
  static const appName = 'REBS HRMS';
  static const companyTimeZone = 'Asia/Kolkata';
  static const officeRadiusMeters = 200.0;

  /// Fixed address for a physical phone after `adb reverse tcp:8080 tcp:8080`.
  /// An Android emulator without that reverse uses http://10.0.2.2:8080.
  /// Override at build time with --dart-define=API_BASE_URL=http://10.0.2.2:8080
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8080',
  );

  static const requestTimeout = Duration(seconds: 20);
}

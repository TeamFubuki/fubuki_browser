class AppVersion {
  const AppVersion._();

  static const String appName = 'Fubuki Browser';
  static const String packageName = 'fubuki_browser';
  static const String versionName = String.fromEnvironment(
    'FUBUKI_APP_VERSION_NAME',
    defaultValue: '0.1.0',
  );
  static const String buildNumber = String.fromEnvironment(
    'FUBUKI_APP_BUILD_NUMBER',
    defaultValue: '1',
  );
  static const String fullVersion = '$versionName+$buildNumber';
}

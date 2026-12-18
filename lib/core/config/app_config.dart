/// Compile-time settings from `--dart-define` or `--dart-define-from-file`.
///
/// Every value here is embedded in the app binary and can be read back.
/// Do not put passwords or other secrets in these defines.
class AppConfig {
  const AppConfig._();

  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static const String libraryUrl = String.fromEnvironment(
    'LIBRARY_URL',
    defaultValue: 'https://thuviennhovietnhat.jp/',
  );
}

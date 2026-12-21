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

  /// Google Sign-In is enabled when `ENABLE_GOOGLE_SIGN_IN` is true.
  static const bool enableGoogleSignIn = bool.fromEnvironment(
    'ENABLE_GOOGLE_SIGN_IN',
    defaultValue: false,
  );

  /// iOS OAuth client ID (`CLIENT_ID` in GoogleService-Info.plist).
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '',
  );

  /// Web OAuth client ID, used as serverClientId so Android returns an idToken.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );

  /// Origin dùng trong email link mời HLV (`/#/coach-invite?...`).
  static const String inviteUrl = String.fromEnvironment(
    'INVITE_URL',
    defaultValue: 'https://kafinit-dev.web.app',
  );
}

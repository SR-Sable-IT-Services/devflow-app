/// Build-time configuration. Override with `--dart-define=NAME=value`.
class AppConfig {
  /// `prod` or `dev`. Use `--dart-define-from-file=env/dev.json` (local
  /// backend with test payment keys) or `env/prod.json`.
  static const env = String.fromEnvironment('APP_ENV', defaultValue: 'prod');
  static bool get isProd => env == 'prod';

  /// Production is the only live backend. Payments and logins against it are real.
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://devflowacademy.com/api/v1',
  );
  static const siteUrl = String.fromEnvironment(
    'SITE_URL',
    defaultValue: 'https://devflowacademy.com',
  );

  /// Web client id of the Google OAuth project (the backend verifies ID tokens
  /// whose audience is this id). Google sign-in is hidden while this is empty.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static bool get googleSignInEnabled => googleServerClientId.isNotEmpty;
}

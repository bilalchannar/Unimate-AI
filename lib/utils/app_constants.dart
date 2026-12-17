abstract final class AppConstants {
  static const appName = 'UniMate AI';
  static const tagline = 'Your Smart University Companion';
  static const developmentApiUrl = String.fromEnvironment(
    'DEV_API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );
  static const productionApiUrl = String.fromEnvironment(
    'PROD_API_BASE_URL',
    defaultValue: '',
  );
  static const appEnvironment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );
}

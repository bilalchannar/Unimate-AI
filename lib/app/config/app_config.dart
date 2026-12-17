abstract final class AppConfig {
  static const environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'development',
  );

  static const developmentApiBaseUrl = String.fromEnvironment(
    'DEV_API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  static const productionApiBaseUrl = String.fromEnvironment(
    'PROD_API_BASE_URL',
    defaultValue: '',
  );

  static String get apiBaseUrl => environment == 'production'
      ? productionApiBaseUrl
      : developmentApiBaseUrl;
}

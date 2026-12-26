import 'package:flutter/foundation.dart';

/// Values that are chosen when the app is built, with `--dart-define`.
abstract final class AppConstants {
  static const developmentApiUrl = String.fromEnvironment('DEV_API_BASE_URL');
  static const productionApiUrl = String.fromEnvironment('PROD_API_BASE_URL');

  /// Release builds always use production settings.
  static const isProduction =
      kReleaseMode ||
      String.fromEnvironment('APP_ENV', defaultValue: 'development') !=
          'development';
}

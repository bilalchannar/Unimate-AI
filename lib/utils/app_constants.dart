import 'package:flutter/foundation.dart';

/// Values that are chosen when the app is built, with `--dart-define`.
abstract final class AppConstants {
  static const developmentApiUrl = String.fromEnvironment('DEV_API_BASE_URL');
  static const productionApiUrl = String.fromEnvironment('PROD_API_BASE_URL');

  /// A release build is for students, unless it is asked to be something else.
  static const isProduction =
      String.fromEnvironment(
        'APP_ENV',
        defaultValue: kReleaseMode ? 'production' : 'development',
      ) ==
      'production';
}

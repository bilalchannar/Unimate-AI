import 'package:flutter/foundation.dart';

import 'app_constants.dart';

String getApiBaseUrl() {
  if (AppConstants.appEnvironment == 'production') {
    return AppConstants.productionApiUrl;
  }
  if (kIsWeb && ['localhost', '127.0.0.1'].contains(Uri.base.host)) {
    return const String.fromEnvironment(
      'DEV_API_BASE_URL',
      defaultValue: 'http://127.0.0.1:8001/api/v1',
    );
  }
  return AppConstants.developmentApiUrl;
}

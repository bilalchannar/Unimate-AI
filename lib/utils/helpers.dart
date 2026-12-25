import 'package:flutter/foundation.dart';

import 'app_constants.dart';

/// The address of the AI server. Empty when a production build was made
/// without one.
String getApiBaseUrl() {
  if (AppConstants.isProduction) return AppConstants.productionApiUrl;
  if (AppConstants.developmentApiUrl.isNotEmpty) {
    return AppConstants.developmentApiUrl;
  }
  // 10.0.2.2 is this computer, seen from the Android emulator.
  return kIsWeb
      ? 'http://127.0.0.1:8001/api/v1'
      : 'http://10.0.2.2:8000/api/v1';
}

/// Students send their sign-in along, so only https is allowed. The computer
/// itself is the one exception, while developing.
bool isSafeApiUrl(String url, {required bool isProduction}) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return false;
  if (uri.scheme == 'https') return true;
  return !isProduction &&
      uri.scheme == 'http' &&
      ['localhost', '127.0.0.1', '10.0.2.2'].contains(uri.host);
}

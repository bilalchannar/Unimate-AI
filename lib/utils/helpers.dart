import 'app_constants.dart';

String getApiBaseUrl() {
  if (AppConstants.appEnvironment == 'production') {
    return AppConstants.productionApiUrl;
  }
  return AppConstants.developmentApiUrl;
}

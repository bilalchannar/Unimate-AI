import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/utils/app_constants.dart';
import 'package:unimate_ai/utils/helpers.dart';

void main() {
  test('the sign-in is only sent over https, except to this computer', () {
    bool isSafe(String url, {bool production = false}) =>
        isSafeApiUrl(url, isProduction: production);
    expect(isSafe('https://api.example.com/api/v1'), isTrue);
    expect(isSafe('https://api.example.com/api/v1', production: true), isTrue);
    expect(isSafe('http://10.0.2.2:8000/api/v1'), isTrue);
    expect(isSafe('http://127.0.0.1:8001/api/v1'), isTrue);
    expect(isSafe('http://127.0.0.1:8001/api/v1', production: true), isFalse);
    for (final host in [
      'localhost',
      'localhost.',
      '127.0.0.1',
      '[::1]',
      '10.0.2.2',
    ]) {
      expect(isSafe('https://$host/api/v1', production: true), isFalse);
    }
    for (final url in [
      'https://user@api.example.com',
      'https://api.example.com?query',
      'https://api.example.com#fragment',
      '',
      'api.example.com',
      'http://api.example.com/api/v1',
      'http://192.168.1.114:8000/api/v1',
      'http://localhost.example.com/api/v1',
      'ftp://localhost/api/v1',
    ]) {
      expect(isSafe(url), isFalse, reason: url);
    }
  });

  test('a development build finds the server on this computer', () {
    expect(AppConstants.isProduction, isFalse);
    expect(getApiBaseUrl(), 'http://10.0.2.2:8000/api/v1');
    expect(isSafeApiUrl(getApiBaseUrl(), isProduction: false), isTrue);
  });
}

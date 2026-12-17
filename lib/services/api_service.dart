import 'package:dio/dio.dart';

import '../utils/helpers.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: getApiBaseUrl(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: const {'Accept': 'application/json'},
    ),
  );

  Future<Response<dynamic>> get(String path) async {
    return _dio.get(path);
  }
}

import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  Future<Map<String, dynamic>> sendStudyQuestion({
    required String message,
    required String language,
    required List<Map<String, String>> history,
    List<String> courseContext = const [],
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Please sign in to use AI Tutor.');
    final endpoint = Uri.tryParse(_dio.options.baseUrl);
    if (endpoint == null ||
        endpoint.host.isEmpty ||
        (endpoint.scheme != 'https' &&
            !['10.0.2.2', 'localhost', '127.0.0.1'].contains(endpoint.host))) {
      throw StateError('Configure a secure AI backend URL.');
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw StateError('Sign in again.');
    final response = await _dio.post<Map<String, dynamic>>(
      '/ai/chat',
      data: {
        'message': message,
        'language': language,
        'history': history,
        'courseContext': courseContext,
      },
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    final data = response.data;
    if (data == null ||
        data['reply'] is! String ||
        (data['reply'] as String).trim().isEmpty) {
      throw const FormatException('AI service returned an invalid response.');
    }
    return data;
  }

  Future<Map<String, dynamic>> processPdf({
    required String filePath,
    required String fileName,
    required String courseId,
    required String courseName,
    required String mode,
    String? resourceId,
    String summaryType = 'Short',
    int questionCount = 10,
    String difficulty = 'Medium',
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw StateError('Please sign in to process course material.');
    }
    final file = File(filePath);
    if (!await file.exists()) {
      throw StateError(
        'The selected PDF is no longer available. Select it again.',
      );
    }
    final length = await file.length();
    if (length == 0) {
      throw StateError('The selected PDF is empty.');
    }
    if (length > 10 * 1024 * 1024) {
      throw StateError('Choose a PDF smaller than 10 MB.');
    }
    if (!fileName.toLowerCase().endsWith('.pdf')) {
      throw StateError('Select a PDF file.');
    }
    final header = await file
        .openRead(0, 5)
        .fold<BytesBuilder>(
          BytesBuilder(),
          (builder, bytes) => builder..add(bytes),
        );
    if (String.fromCharCodes(header.takeBytes()) != '%PDF-') {
      throw StateError('This file is not a readable PDF.');
    }

    final endpoint = Uri.tryParse(_dio.options.baseUrl);
    if (endpoint == null ||
        endpoint.host.isEmpty ||
        (endpoint.scheme != 'https' &&
            !['10.0.2.2', 'localhost', '127.0.0.1'].contains(endpoint.host))) {
      throw StateError('Configure a secure AI backend URL.');
    }
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) throw StateError('Sign in again.');
    final data = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: fileName),
      'courseId': courseId,
      'courseName': courseName,
      'resourceName': fileName,
      'resourceId': ?resourceId,
      'mode': mode,
      'summaryType': summaryType,
      'questionCount': questionCount,
      'difficulty': difficulty,
    });
    final response = await _dio.post<Map<String, dynamic>>(
      '/ai/materials/process',
      data: data,
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    if (response.data == null) {
      throw const FormatException('AI service returned an empty response.');
    }
    return response.data!;
  }
}

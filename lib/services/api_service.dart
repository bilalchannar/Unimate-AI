import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import 'app_preferences.dart';

import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../utils/helpers.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: getApiBaseUrl(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 105),
      sendTimeout: const Duration(seconds: 45),
      followRedirects: false,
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
    final data = await postAi(
      '/ai/chat',
      data: {
        'message': message,
        'language': language,
        'history': history.length > 20
            ? history.sublist(history.length - 20)
            : history,
        'courseContext': courseContext,
      },
    );
    if (data['reply'] is! String || (data['reply'] as String).trim().isEmpty) {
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
    String? topic,
    String summaryType = 'Short',
    int questionCount = 10,
    String difficulty = 'Medium',
  }) async {
    final bytes = topic == null && filePath.startsWith('data:application/pdf')
        ? Uri.parse(filePath).data!.contentAsBytes()
        : null;
    if (bytes != null) {
      if (bytes.length > 10 * 1024 * 1024 ||
          String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        throw StateError('Choose a readable PDF up to 10 MB.');
      }
    } else if (topic == null) {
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
    }
    final data = FormData.fromMap({
      'language': AppPreferences.instance.language,
      'topic': ?topic,
      if (topic == null)
        'file': bytes != null
            ? MultipartFile.fromBytes(bytes, filename: fileName)
            : await MultipartFile.fromFile(filePath, filename: fileName),
      'courseId': courseId,
      'courseName': courseName,
      'resourceName': fileName,
      'resourceId': ?resourceId,
      'mode': mode,
      'summaryType': summaryType,
      'questionCount': questionCount,
      'difficulty': difficulty,
    });
    return postAi('/ai/materials/process', data: data);
  }

  Future<Map<String, dynamic>> postAi(
    String path, {
    required Object data,
  }) async {
    final endpoint = Uri.tryParse(_dio.options.baseUrl);
    if (endpoint == null ||
        endpoint.host.isEmpty ||
        !(endpoint.scheme == 'https' ||
            (endpoint.scheme == 'http' &&
                [
                  'localhost',
                  '127.0.0.1',
                  '10.0.2.2',
                ].contains(endpoint.host)))) {
      throw StateError('Configure the secure AI server URL.');
    }
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token == null || token.isEmpty) throw StateError('Sign in again.');
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (response.data == null) throw StateError('Empty AI response.');
      return response.data!;
    } on DioException catch (e) {
      final body = e.response?.data;
      if (body is Map && body['detail'] is String) {
        throw StateError(body['detail'] as String);
      }
      throw StateError(
        e.type == DioExceptionType.receiveTimeout
            ? 'Request timed out. Try again.'
            : 'Cannot reach the AI server. Check your connection.',
      );
    }
  }
}

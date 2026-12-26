import 'package:supabase_flutter/supabase_flutter.dart';

import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../models/course_model.dart';
import '../models/resource_model.dart';
import '../models/student_plan.dart';
import '../services/resource_service.dart';

class ResourcesController {
  ResourcesController({ResourceService? service})
    : _service = service ?? ResourceService();

  final ResourceService _service;
  List<ResourceModel> resources = [];
  bool isLoading = true;
  String? errorMessage;

  /// Set when an upload did not fit into the space of the plan.
  PlanLimitError? limit;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    try {
      resources = await _service.getResources();
    } on StorageException catch (error) {
      errorMessage = _storageMessage(error);
    } catch (_) {
      errorMessage =
          'Resources could not be loaded. Check your connection and try again.';
    } finally {
      isLoading = false;
    }
  }

  Future<String?> upload({
    required PlatformFile file,
    required CourseModel course,
    required void Function(double progress) onProgress,
  }) async {
    limit = null;
    try {
      await _service.upload(file: file, course: course, onProgress: onProgress);
      return null;
    } on StateError catch (error) {
      if (error is PlanLimitError) limit = error;
      return error.message;
    } on StorageException catch (error) {
      return _storageMessage(error);
    } catch (error) {
      return 'Upload failed. Please check your connection and try again.';
    }
  }

  Future<String?> delete(ResourceModel resource) async {
    try {
      await _service.delete(resource);
      return null;
    } on StorageException catch (error) {
      return _storageMessage(error);
    } catch (_) {
      return 'Resource could not be deleted. Please try again.';
    }
  }

  Future<File> downloadToFile(ResourceModel resource) =>
      _service.downloadToFile(resource);

  String _storageMessage(StorageException error) => switch (error.statusCode) {
    '401' || '403' => 'Sign in again to use your files.',
    '413' => 'Choose a PDF no larger than 10 MB.',
    '404' => 'This file could not be found.',
    _ => 'This file could not be processed. Try again shortly.',
  };
}

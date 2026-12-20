import 'dart:io';

import 'package:file_picker/file_picker.dart';

import '../models/course_model.dart';
import '../models/resource_model.dart';
import '../services/resource_service.dart';

class ResourcesController {
  ResourcesController({ResourceService? service})
    : _service = service ?? ResourceService();

  final ResourceService _service;
  List<ResourceModel> resources = [];
  bool isLoading = true;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    try {
      resources = await _service.getResources();
    } catch (_) {
      errorMessage =
          'Resources could not be loaded. Check Firebase access and try again.';
    } finally {
      isLoading = false;
    }
  }

  Future<String?> upload({
    required PlatformFile file,
    required CourseModel course,
    required void Function(double progress) onProgress,
  }) async {
    try {
      await _service.upload(file: file, course: course, onProgress: onProgress);
      return null;
    } on StateError catch (error) {
      return error.message;
    } catch (error) {
      return 'Upload failed. Check your connection and Firebase Storage rules.';
    }
  }

  Future<String?> delete(ResourceModel resource) async {
    try {
      await _service.delete(resource);
      return null;
    } catch (_) {
      return 'Resource could not be deleted. Please try again.';
    }
  }

  Future<File> downloadToFile(ResourceModel resource) =>
      _service.downloadToFile(resource);
}

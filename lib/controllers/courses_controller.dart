import '../models/course_model.dart';
import '../services/course_service.dart';

class CoursesController {
  CoursesController({CourseService? service})
    : _service = service ?? CourseService();
  final CourseService _service;

  String? savedId;
  List<CourseModel> courses = [];
  bool isLoading = true;
  String? errorMessage;

  int _request = 0;
  Future<void> load() async {
    final request = ++_request;
    isLoading = true;
    errorMessage = null;
    try {
      final list = await _service.getCourses();
      if (request == _request) courses = list;
    } catch (_) {
      if (request != _request) return;
      errorMessage =
          'Courses could not be loaded. Check your connection and try again.';
    } finally {
      if (request == _request) isLoading = false;
    }
  }

  Future<String?> save(CourseModel course, {String? existingId}) async {
    try {
      savedId = await _service.saveCourse(course, existingId: existingId);
      return null;
    } on StateError catch (error) {
      return error.message;
    } catch (_) {
      return 'Course could not be saved. Please try again.';
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _service.deleteCourse(id);
      return null;
    } on StateError catch (e) {
      return e.message;
    } catch (_) {
      return 'Course could not be deleted. Please try again.';
    }
  }

  Future<CourseModel?> getCourse(String id) => _service.getCourse(id);
}

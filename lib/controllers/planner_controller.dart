import '../models/attendance_model.dart';
import '../models/planner_task_model.dart';
import '../services/planner_service.dart';

class PlannerController {
  PlannerController({PlannerService? service})
    : _service = service ?? PlannerService();
  final PlannerService _service;
  List<PlannerTaskModel> tasks = [];
  bool isLoading = true;
  String? errorMessage;

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    try {
      tasks = await _service.getTasks();
    } catch (_) {
      errorMessage = 'Planner tasks could not be loaded.';
    } finally {
      isLoading = false;
    }
  }

  Future<String?> save(PlannerTaskModel task, {String? id}) async {
    try {
      await _service.saveTask(task, existingId: id);
      return null;
    } catch (_) {
      return 'Task could not be saved. Please try again.';
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _service.deleteTask(id);
      return null;
    } catch (_) {
      return 'Task could not be deleted. Please try again.';
    }
  }

  Future<AttendanceModel?> getAttendance(String courseId) =>
      _service.getAttendance(courseId);
  Future<List<AttendanceModel>> getAttendanceRecords() =>
      _service.getAttendanceRecords();
  Future<String?> saveAttendance(AttendanceModel record) async {
    try {
      await _service.saveAttendance(record);
      return null;
    } catch (_) {
      return 'Attendance could not be saved. Please try again.';
    }
  }
}

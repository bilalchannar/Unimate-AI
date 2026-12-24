import '../services/academic_record_service.dart';
import '../services/planner_service.dart';
import '../models/planner_task_model.dart';
import '../models/student_model.dart';
import '../services/account_service.dart';

class DashboardController {
  DashboardController({AccountService? accountService})
    : _accountService = accountService ?? AccountService();

  final AccountService _accountService;

  StudentModel? studentProfile;
  List<PlannerTaskModel> classes = [], deadlines = [];
  String? warning;
  bool isLoading = true;
  String? errorMessage;

  bool get hasCurrentUser => _accountService.currentUser != null;

  String get studentName {
    final fullName = studentProfile?.fullName.trim() ?? '';
    if (fullName.isNotEmpty) return fullName.split(RegExp(r'\s+')).first;

    final user = _accountService.currentUser;
    final displayName =
        (user?.userMetadata?['full_name'] as String?)?.trim() ?? '';
    if (displayName.isNotEmpty) return displayName.split(RegExp(r'\s+')).first;

    final emailName = user?.email?.split('@').first.trim() ?? '';
    return emailName.isEmpty ? 'Student' : emailName;
  }

  String greetingFor(DateTime time) {
    if (time.hour < 12) return 'Good morning';
    if (time.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  bool get hasAttendanceData {
    final total = studentProfile?.totalClasses;
    final attended = studentProfile?.attendedClasses;
    return total != null && total > 0 && attended != null;
  }

  double get attendancePercent {
    if (!hasAttendanceData) return 0;
    final total = studentProfile!.totalClasses!;
    final attended = studentProfile!.attendedClasses!;
    return (attended / total).clamp(0.0, 1.0);
  }

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    final user = _accountService.currentUser;
    if (user == null) {
      isLoading = false;
      return;
    }

    try {
      studentProfile = await _accountService.getStudentProfile(user.id);
      if (studentProfile?.profileCompleted != true) return;
      warning = null;
      final planner = PlannerService();
      try {
        final tasks = await planner.getTasks();
        final now = DateTime.now();
        classes = PlannerTaskModel.classesOn(now, tasks);
        deadlines = tasks
            .where((t) => t.taskType != 'Class' && !t.isCompleted)
            .toList();
      } catch (_) {
        warning = 'Planner unavailable';
      }
      try {
        final records = await planner.getAttendanceRecords();
        studentProfile = studentProfile!.copyWith(
          totalClasses: records.fold<int>(0, (n, t) => n + t.classesHeld),
          attendedClasses: records.fold<int>(
            0,
            (n, t) => n + t.classesAttended,
          ),
        );
      } catch (_) {
        warning = 'Attendance unavailable';
      }
      try {
        final data = await AcademicRecordService().load();
        studentProfile = studentProfile!.copyWith(
          replaceGrades: true,
          gpa: (data['semesterGpa'] as num?)?.toDouble(),
          cgpa: (data['estimatedCgpa'] as num?)?.toDouble(),
        );
      } catch (_) {
        warning = 'Academic record unavailable';
      }
    } catch (_) {
      errorMessage = 'Your dashboard data could not be loaded.';
    } finally {
      isLoading = false;
    }
  }
}

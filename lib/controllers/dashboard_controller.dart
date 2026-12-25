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

    warning = null;
    // Everything is asked for at once. A part that fails leaves a warning and
    // does not hide the others.
    Future<T?> part<T>(Future<T> loading, String failure) async {
      try {
        return await loading;
      } catch (_) {
        warning = failure;
        return null;
      }
    }

    final planner = PlannerService();
    try {
      final (profile, tasks, records, grades) = await (
        _accountService.getStudentProfile(user.id),
        part(planner.getTasks(), 'Planner unavailable'),
        part(planner.getAttendanceRecords(), 'Attendance unavailable'),
        part(AcademicRecordService().load(), 'Academic record unavailable'),
      ).wait;
      studentProfile = profile;
      if (profile?.profileCompleted != true) return;
      if (tasks != null) {
        classes = PlannerTaskModel.classesOn(DateTime.now(), tasks);
        deadlines = tasks
            .where((t) => t.taskType != 'Class' && !t.isCompleted)
            .toList();
      }
      if (records != null) {
        studentProfile = studentProfile!.copyWith(
          totalClasses: records.fold<int>(0, (n, t) => n + t.classesHeld),
          attendedClasses: records.fold<int>(
            0,
            (n, t) => n + t.classesAttended,
          ),
        );
      }
      if (grades != null) {
        studentProfile = studentProfile!.copyWith(
          replaceGrades: true,
          gpa: (grades['semesterGpa'] as num?)?.toDouble(),
          cgpa: (grades['estimatedCgpa'] as num?)?.toDouble(),
        );
      }
    } catch (_) {
      errorMessage = 'Your dashboard data could not be loaded.';
    } finally {
      isLoading = false;
    }
  }
}

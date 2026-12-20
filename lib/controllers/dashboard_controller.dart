import '../services/academic_record_service.dart';
import '../services/planner_service.dart';
import '../models/planner_task_model.dart';
import '../models/student_model.dart';
import '../services/firebase_service.dart';

class DashboardController {
  DashboardController({FirebaseService? firebaseService})
    : _firebaseService = firebaseService ?? FirebaseService();

  final FirebaseService _firebaseService;

  StudentModel? studentProfile;
  List<PlannerTaskModel> classes = [], deadlines = [];
  String? warning;
  bool isLoading = true;
  String? errorMessage;

  bool get hasCurrentUser => _firebaseService.currentUser != null;

  String get studentName {
    final fullName = studentProfile?.fullName.trim() ?? '';
    if (fullName.isNotEmpty) return fullName.split(RegExp(r'\s+')).first;

    final user = _firebaseService.currentUser;
    final displayName = user?.displayName?.trim() ?? '';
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
    final user = _firebaseService.currentUser;
    if (user == null) {
      isLoading = false;
      return;
    }

    try {
      studentProfile = await _firebaseService.getStudentProfile(user.uid);
      if (studentProfile?.profileCompleted != true) return;
      warning = null;
      final planner = PlannerService();
      try {
        final tasks = await planner.getTasks();
        final now = DateTime.now();
        classes = tasks
            .where(
              (t) =>
                  t.taskType == 'Class' &&
                  t.dueDate.year == now.year &&
                  t.dueDate.month == now.month &&
                  t.dueDate.day == now.day,
            )
            .toList();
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

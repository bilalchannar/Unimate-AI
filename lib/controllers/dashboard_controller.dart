import '../models/student_model.dart';
import '../services/firebase_service.dart';

class DashboardController {
  DashboardController({FirebaseService? firebaseService})
    : _firebaseService = firebaseService ?? FirebaseService();

  final FirebaseService _firebaseService;

  StudentModel? studentProfile;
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
    } catch (_) {
      errorMessage = 'Your dashboard data could not be loaded.';
    } finally {
      isLoading = false;
    }
  }
}

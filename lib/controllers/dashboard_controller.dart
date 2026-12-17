class DashboardController {
  String getWelcomeMessage(String studentName) {
    if (studentName.isEmpty) {
      return 'Your Smart University Companion';
    }
    return 'Welcome, $studentName';
  }
}

import 'course_model.dart';

class GpaCourseModel {
  const GpaCourseModel({
    required this.course,
    this.grade,
    required this.creditHours,
  });
  final CourseModel course;
  final String? grade;
  final int creditHours;

  double? get gradePoints => gpaGradePoints[grade];
  double get qualityPoints => (gradePoints ?? 0) * creditHours;
}

const Map<String, double> gpaGradePoints = {
  'A': 4.0,
  'A-': 3.7,
  'B+': 3.3,
  'B': 3.0,
  'B-': 2.7,
  'C+': 2.3,
  'C': 2.0,
  'D': 1.0,
  'F': 0.0,
};

double? calculateSemesterGpa(List<GpaCourseModel> courses) {
  final graded = courses
      .where((item) => item.gradePoints != null && item.creditHours > 0)
      .toList();
  final credits = graded.fold<int>(0, (sum, item) => sum + item.creditHours);
  if (credits == 0) return null;
  final points = graded.fold<double>(
    0,
    (sum, item) => sum + item.qualityPoints,
  );
  return points / credits;
}

double? calculateEstimatedCgpa({
  required double? previousCgpa,
  required int previousCreditHours,
  required double? semesterGpa,
  required int semesterCreditHours,
}) {
  if (semesterGpa == null || semesterCreditHours <= 0) return null;
  if (previousCgpa == null || previousCreditHours <= 0) return semesterGpa;
  final totalCredits = previousCreditHours + semesterCreditHours;
  return (previousCgpa * previousCreditHours +
          semesterGpa * semesterCreditHours) /
      totalCredits;
}

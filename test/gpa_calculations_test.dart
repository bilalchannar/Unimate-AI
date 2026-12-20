import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/models/course_model.dart';
import 'package:unimate_ai/models/gpa_course_model.dart';

CourseModel _course(String id, int credits) => CourseModel(
  courseId: id,
  courseName: 'Course $id',
  courseCode: id,
  creditHours: credits,
  instructor: '',
  description: '',
);

void main() {
  group('GPA calculations on the 4.0 scale', () {
    test('uses credit weighted grade points', () {
      final gpa = calculateSemesterGpa([
        GpaCourseModel(course: _course('A', 4), grade: 'A', creditHours: 4),
        GpaCourseModel(course: _course('B', 3), grade: 'B', creditHours: 3),
      ]);
      expect(gpa, closeTo(3.5714285714, 0.0000001));
    });

    test(
      'ignores courses without a grade and returns null without credits',
      () {
        final gpa = calculateSemesterGpa([
          GpaCourseModel(course: _course('A', 3), grade: null, creditHours: 3),
        ]);
        expect(gpa, isNull);
      },
    );

    test('calculates weighted cumulative estimate', () {
      final cgpa = calculateEstimatedCgpa(
        previousCgpa: 3.4,
        previousCreditHours: 40,
        semesterGpa: 3.8,
        semesterCreditHours: 12,
      );
      expect(cgpa, closeTo(3.4923076923, 0.0000001));
    });

    test('uses current GPA as the first semester CGPA', () {
      expect(
        calculateEstimatedCgpa(
          previousCgpa: null,
          previousCreditHours: 0,
          semesterGpa: 3.75,
          semesterCreditHours: 12,
        ),
        3.75,
      );
    });
  });
}

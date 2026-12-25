import 'course_service.dart';
import '../models/gpa_course_model.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'student_store.dart';

class AcademicRecordService {
  AcademicRecordService({StudentStore? store, GoTrueClient? auth})
    : _store = store ?? StudentStore.instance,
      _auth = auth ?? Supabase.instance.client.auth;
  final StudentStore _store;
  final GoTrueClient _auth;

  StudentDocument get _record {
    final uid = _auth.currentUser?.id;
    if (uid == null) throw StateError('Please sign in first.');
    return _store.scope(uid).collection('academic_records').doc('current');
  }

  Future<Map<String, dynamic>> load() async {
    final (snapshot, courses) = await (
      _record.get(),
      CourseService().getCourses(),
    ).wait;
    final record = snapshot.data() ?? <String, dynamic>{};
    final grades = record['grades'] as Map? ?? {};
    final credits = record['creditHours'] as Map? ?? {};
    final excluded = record['excludedCourseIds'] as List? ?? [];
    final entries = [
      for (final c in courses)
        if (!excluded.contains(c.courseId) && grades[c.courseId] != null)
          GpaCourseModel(
            course: c,
            grade: grades[c.courseId],
            creditHours: credits[c.courseId] ?? c.creditHours,
          ),
    ];
    final gpa = calculateSemesterGpa(entries);
    record['semesterGpa'] = gpa;
    record['estimatedCgpa'] = calculateEstimatedCgpa(
      previousCgpa: (record['previousCgpa'] as num?)?.toDouble(),
      previousCreditHours: record['previousCreditHours'] ?? 0,
      semesterGpa: gpa,
      semesterCreditHours: entries
          .where((e) => e.gradePoints != null)
          .fold<int>(0, (n, e) => n + e.creditHours),
    );
    return record;
  }

  Future<void> save(Map<String, dynamic> values) async {
    await _record.set({...values, 'updatedAt': DateTime.now()}, merge: true);
  }
}

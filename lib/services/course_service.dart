import 'package:supabase_flutter/supabase_flutter.dart';

import 'student_store.dart';

import '../models/course_model.dart';

class CourseService {
  final StudentStore _store = StudentStore.instance;
  final GoTrueClient _auth = Supabase.instance.client.auth;

  StudentCollection _coursesFor(String uid) =>
      _store.scope(uid).collection('courses');

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to manage courses.');
    return user.id;
  }

  Future<List<CourseModel>> getCourses() async {
    final snapshot = await _coursesFor(_uid).orderBy('courseName').get();
    return snapshot.docs
        .map((doc) => CourseModel.fromMap(doc.id, doc.data()))
        .toList();
  }

  Future<CourseModel?> getCourse(String courseId) async {
    final doc = await _coursesFor(_uid).doc(courseId).get();
    if (!doc.exists || doc.data() == null) return null;
    return CourseModel.fromMap(doc.id, doc.data()!);
  }

  Future<String> saveCourse(CourseModel course, {String? existingId}) async {
    final collection = _coursesFor(_uid);
    final duplicate = await collection
        .where('courseCode', isEqualTo: course.courseCode.trim().toUpperCase())
        .get();
    if (duplicate.docs.any((doc) => doc.id != existingId)) {
      throw StateError('A course with this code already exists.');
    }
    final reference = existingId == null
        ? collection.doc()
        : collection.doc(existingId);
    final data = course.toMap(includeCreatedAt: existingId == null);
    data['courseId'] = reference.id;
    await reference.set(data, merge: true);
    return reference.id;
  }

  Future<void> deleteCourse(String courseId) async {
    final root = _store.scope(_uid);
    for (final name in ['resources', 'planner_tasks']) {
      if ((await root
              .collection(name)
              .where('courseId', isEqualTo: courseId)
              .limit(1)
              .get())
          .docs
          .isNotEmpty) {
        throw StateError(
          'Remove linked files, tasks and scheduled classes first.',
        );
      }
    }
    await root.deleteCourse(courseId);
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/course_model.dart';
import '../models/planner_task_model.dart';
import '../models/quiz_model.dart';
import '../models/study_plan_model.dart';

class StudyPlanService {
  StudyPlanService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to make a study plan.');
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _student =>
      _firestore.collection('students').doc(_uid).collection('courses');
  CollectionReference<Map<String, dynamic>> get _plans =>
      _firestore.collection('students').doc(_uid).collection('study_plans');

  Future<StudyPlanModel?> getLatestPlan() async {
    final snapshot = await _plans.get();
    if (snapshot.docs.isEmpty) return null;
    final docs = snapshot.docs.toList()
      ..sort((a, b) {
        final aDate = a.data()['generatedAt'];
        final bDate = b.data()['generatedAt'];
        final aTime = aDate is Timestamp ? aDate.millisecondsSinceEpoch : 0;
        final bTime = bDate is Timestamp ? bDate.millisecondsSinceEpoch : 0;
        return bTime.compareTo(aTime);
      });
    return StudyPlanModel.fromMap(docs.first.id, docs.first.data());
  }

  Future<StudyPlanModel> generate(int hours) async {
    if (hours < 1 || hours > 40) {
      throw ArgumentError('Choose between 1 and 40 hours per week.');
    }
    final coursesSnapshot = await _student.get();
    if (coursesSnapshot.docs.isEmpty) {
      throw StateError('Add a course before generating a study plan.');
    }
    final courses = coursesSnapshot.docs
        .map((doc) => CourseModel.fromMap(doc.id, doc.data()))
        .toList();
    final root = _firestore.collection('students').doc(_uid);
    final taskSnapshot = await root.collection('planner_tasks').get();
    final now = DateTime.now();
    final occupied = taskSnapshot.docs
        .where((d) => d.data()['taskType'] == 'Class')
        .map((d) => PlannerTaskModel.fromMap(d.id, d.data()).dueDate);
    final slots = studySlots(now, occupied, hours);
    final tasks =
        taskSnapshot.docs
            .map((doc) => PlannerTaskModel.fromMap(doc.id, doc.data()))
            .where(
              (task) =>
                  task.taskType != 'Class' &&
                  !task.isCompleted &&
                  task.dueDate.isAfter(DateTime.now()) &&
                  task.dueDate.isBefore(
                    DateTime.now().add(const Duration(days: 8)),
                  ),
            )
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    final attemptSnapshot = await root.collection('quiz_attempts').get();
    final attempts = attemptSnapshot.docs
        .map((doc) => QuizAttemptModel.fromMap(doc.id, doc.data()))
        .toList();

    final weakTopics = <String, (CourseModel, double)>{};
    final topicStats = <String, List<int>>{};
    final topicCourses = <String, CourseModel>{};
    for (final attempt in attempts) {
      final course = courses
          .where((item) => item.courseId == attempt.courseId)
          .firstOrNull;
      if (course == null) continue;
      for (var index = 0; index < attempt.questions.length; index++) {
        final question = attempt.questions[index];
        if (question.topic.isEmpty) continue;
        final key = '${course.courseId}::${question.topic}';
        final stats = topicStats.putIfAbsent(key, () => [0, 0]);
        stats[1]++;
        if (index < attempt.answers.length &&
            attempt.answers[index] == question.correctAnswer) {
          stats[0]++;
        }
        topicCourses[key] = course;
      }
    }
    for (final entry in topicStats.entries) {
      final accuracy = entry.value[0] / entry.value[1] * 100;
      if (accuracy < 80) {
        weakTopics[entry.key] = (topicCourses[entry.key]!, accuracy);
      }
    }
    final candidates =
        <({CourseModel course, String topic, String priority})>[];
    for (final entry in weakTopics.entries) {
      final name = entry.key.split('::').last;
      candidates.add((course: entry.value.$1, topic: name, priority: 'High'));
    }
    for (final task in tasks) {
      final course = courses
          .where((item) => item.courseId == task.courseId)
          .firstOrNull;
      if (course != null) {
        candidates.add((
          course: course,
          topic: 'Prepare for ${task.title}',
          priority: task.priority,
        ));
      }
    }
    if (candidates.isEmpty) {
      for (final course in courses) {
        candidates.add((
          course: course,
          topic: 'Review ${course.courseName} materials',
          priority: 'Medium',
        ));
      }
    }
    final count = hours;
    final monday = DateTime(now.year, now.month, now.day);
    final blocks = <StudyBlockModel>[];
    for (var index = 0; index < count; index++) {
      final date = slots[index];
      final hour = date.hour;
      final eligible = candidates
          .where(
            (c) => !tasks.any(
              (t) =>
                  t.courseId == c.course.courseId &&
                  c.topic == 'Prepare for ${t.title}' &&
                  t.dueDate.isBefore(date.add(const Duration(hours: 1))),
            ),
          )
          .toList();
      final fallback = courses[index % courses.length];
      final candidate = eligible.isEmpty
          ? (
              course: fallback,
              topic: 'Review ${fallback.courseName}',
              priority: 'Medium',
            )
          : eligible[index % eligible.length];
      final displayHour = hour % 12 == 0 ? 12 : hour % 12;
      final period = hour >= 12 ? 'PM' : 'AM';
      final time = '$displayHour:00 $period';
      blocks.add(
        StudyBlockModel(
          blockId: 'block_$index',
          courseId: candidate.course.courseId,
          courseName: candidate.course.courseName,
          courseCode: candidate.course.courseCode,
          topic: candidate.topic,
          date: date,
          startTime: time,
          durationMinutes: 60,
          priority: candidate.priority,
        ),
      );
    }
    final priorities = <String>[];
    if (weakTopics.isNotEmpty) {
      priorities.add('Revise ${weakTopics.length} weak quiz topics');
    }
    if (tasks.isNotEmpty) {
      priorities.add(
        'Prepare for ${tasks.length} upcoming deadline${tasks.length == 1 ? '' : 's'}',
      );
    }
    if (priorities.isEmpty) priorities.add('Review enrolled course materials');
    final reference = _plans.doc();
    final plan = StudyPlanModel(
      planId: reference.id,
      weekStartDate: monday,
      availableHoursPerWeek: hours,
      blocks: blocks,
      priorities: priorities,
      generatedAt: DateTime.now(),
    );
    await reference.set(plan.toMap());
    return plan;
  }
}

// Rolling seven-day plan, with one-hour classes and study periods.
List<DateTime> studySlots(DateTime now, Iterable<DateTime> classes, int count) {
  final slots = <DateTime>[];
  for (var hour = 8; hour <= 21; hour++) {
    for (var day = 0; day < 7; day++) {
      final date = DateTime(now.year, now.month, now.day + day, hour);
      if (date.isAfter(now) &&
          !classes.any((start) => start.difference(date).inMinutes.abs() < 60)) {
        slots.add(date);
      }
      if (slots.length == count) return slots..sort();
    }
  }
  throw StateError('Not enough free hours this week.');
}

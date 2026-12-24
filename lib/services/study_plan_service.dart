import 'package:supabase_flutter/supabase_flutter.dart';

import 'api_service.dart';
import 'app_preferences.dart';

import 'student_store.dart';

import '../models/course_model.dart';
import '../models/planner_task_model.dart';
import '../models/quiz_model.dart';
import '../models/study_plan_model.dart';

class StudyPlanService {
  StudyPlanService({StudentStore? store, GoTrueClient? auth})
    : _store = store ?? StudentStore.instance,
      _auth = auth ?? Supabase.instance.client.auth;
  final StudentStore _store;
  final GoTrueClient _auth;
  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Please sign in to make a study plan.');
    return user.id;
  }

  StudentCollection get _student => _store.scope(_uid).collection('courses');
  StudentCollection get _plans => _store.scope(_uid).collection('study_plans');

  Future<StudyPlanModel?> getLatestPlan() async {
    final snapshot = await _plans.get();
    if (snapshot.docs.isEmpty) return null;
    final docs = snapshot.docs.toList()
      ..sort((a, b) {
        final aDate = a.data()['generatedAt'];
        final bDate = b.data()['generatedAt'];
        final aTime = aDate is DateTime ? aDate.millisecondsSinceEpoch : 0;
        final bTime = bDate is DateTime ? bDate.millisecondsSinceEpoch : 0;
        return bTime.compareTo(aTime);
      });
    return StudyPlanModel.fromMap(docs.first.id, docs.first.data());
  }

  Future<StudyPlanModel> generate(int hours) async {
    if (hours < 1 || hours > 40) {
      throw ArgumentError('Choose between 1 and 40 hours per week.');
    }
    final owner = _uid;
    final coursesSnapshot = await _student.get();
    if (coursesSnapshot.docs.isEmpty) {
      throw StateError('Add a course before generating a study plan.');
    }
    final courses = coursesSnapshot.docs
        .map((doc) => CourseModel.fromMap(doc.id, doc.data()))
        .toList();
    final root = _store.scope(_uid);
    final taskSnapshot = await root.collection('planner_tasks').get();
    final now = DateTime.now();
    final planned = [
      for (final doc in taskSnapshot.docs)
        PlannerTaskModel.fromMap(doc.id, doc.data()),
    ];
    final occupied = [
      for (var day = 0; day <= 7; day++)
        for (final lesson in PlannerTaskModel.classesOn(
          DateTime(now.year, now.month, now.day + day),
          planned,
        ))
          lesson.dueDate,
    ];
    final slots = studySlots(now, occupied, hours);
    final tasks =
        planned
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
    final response = await ApiService().postAi(
      '/ai/study-plan',
      data: {
        'language': AppPreferences.instance.language,
        'slots': slots.map((t) => t.toIso8601String()).toList(),
        'subjects': [
          for (final c in courses)
            {
              'courseId': c.courseId,
              'name': c.courseName,
              'weak': weakTopics.entries
                  .where((e) => e.value.$1.courseId == c.courseId)
                  .map((e) => e.key.split('::').last)
                  .take(50)
                  .toList(),
            },
        ],
        'deadlines': [
          for (final t in tasks.take(100))
            {
              'courseId': t.courseId,
              'title': t.title,
              'kind': t.taskType,
              'due': t.dueDate.toIso8601String(),
              'priority': t.priority,
            },
        ],
      },
    );
    final generated = response['blocks'] as List;
    if (generated.length != hours || owner != _uid) {
      throw StateError('The plan did not match this session.');
    }
    final count = hours;
    final monday = DateTime(now.year, now.month, now.day);
    final blocks = <StudyBlockModel>[];
    for (var index = 0; index < count; index++) {
      final date = slots[index];
      final hour = date.hour;
      final item = generated[index] as Map;
      final candidate = (
        course: courses.firstWhere((c) => c.courseId == item['courseId']),
        topic: item['topic'] as String,
        priority: item['priority'] as String,
      );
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
    final priorities = List<String>.from(response['priorities'] as List);
    final reference = _plans.doc();
    final plan = StudyPlanModel(
      planId: reference.id,
      weekStartDate: monday,
      availableHoursPerWeek: hours,
      blocks: blocks,
      priorities: priorities,
      generatedAt: DateTime.now(),
    );
    await reference.set({...plan.toMap(), 'source': 'gemini'});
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
          !classes.any(
            (start) => start.difference(date).inMinutes.abs() < 60,
          )) {
        slots.add(date);
      }
      if (slots.length == count) return slots..sort();
    }
  }
  throw StateError('Not enough free hours this week.');
}

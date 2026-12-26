import '../models/attendance_model.dart';
import '../models/planner_task_model.dart';
import '../models/quiz_model.dart';
import '../models/weekly_report_model.dart';
import '../views/weak_topics_screen.dart' show topicAccuracy;
import 'api_service.dart';
import 'app_preferences.dart';
import 'planner_service.dart';
import 'quiz_service.dart';
import 'student_store.dart';

class WeeklyReportService {
  StudentCollection get _reports =>
      StudentStore.instance.collection('weekly_reports');

  /// The Monday of the week that [day] is in.
  static DateTime mondayOf(DateTime day) =>
      DateTime(day.year, day.month, day.day - (day.weekday - 1));

  /// Every saved report, newest first.
  Future<List<WeeklyReportModel>> getReports() async {
    final rows = await _reports.get();
    return [for (final row in rows.docs) WeeklyReportModel.fromMap(row.data())]
      ..sort((a, b) => b.weekStart.compareTo(a.weekStart));
  }

  /// Writes and saves the report about the last seven days.
  Future<WeeklyReportModel> create() async {
    final now = DateTime.now();
    final (attempts, tasks, attendance) = await (
      QuizService().getAttempts(),
      PlannerService().getTasks(),
      PlannerService().getAttendanceRecords(),
    ).wait;
    final data = weekOf(now, attempts, tasks, attendance);
    if (data == null) {
      throw StateError(
        'There is nothing to report yet. Take a quiz, add a task or record attendance first.',
      );
    }
    final answer = await ApiService().postAi(
      '/ai/weekly-report',
      data: {'language': AppPreferences.instance.language, ...data},
    );
    final monday = mondayOf(now);
    final report = WeeklyReportModel.fromMap({
      ...answer,
      'weekStart': monday,
      'createdAt': now,
    });
    await _reports.doc(PlannerTaskModel.dayKey(monday)).set(report.toMap());
    return report;
  }

  /// What happened in the seven days before [now], and what is due in the next
  /// seven. Null when there is nothing to write about.
  static Map<String, dynamic>? weekOf(
    DateTime now,
    List<QuizAttemptModel> attempts,
    List<PlannerTaskModel> tasks,
    List<AttendanceModel> attendance,
  ) {
    String label(String text, String otherwise) {
      final value = text.trim();
      if (value.isEmpty) return otherwise;
      return value.length > 250 ? value.substring(0, 250) : value;
    }

    final start = now.subtract(const Duration(days: 7));
    final end = now.add(const Duration(days: 7));
    final recent = [
      for (final attempt in attempts)
        if (attempt.submittedAt.isAfter(start)) attempt,
    ];
    final deadlines = tasks.where((task) => task.taskType != 'Class');
    List<Map<String, dynamic>> list(bool Function(PlannerTaskModel) test) => [
      for (final task in deadlines.where(test).take(50))
        {
          'title': label(task.title, task.taskType),
          'kind': label(task.taskType, 'Task'),
          'course': label(task.courseName, 'Other'),
          'due': task.dueDate.toIso8601String(),
        },
    ];
    bool wasDue(PlannerTaskModel task) =>
        task.dueDate.isAfter(start) && !task.dueDate.isAfter(now);
    final finished = list((task) => task.isCompleted && wasDue(task));
    final missed = list((task) => !task.isCompleted && wasDue(task));
    final upcoming = list(
      (task) =>
          !task.isCompleted &&
          task.dueDate.isAfter(now) &&
          task.dueDate.isBefore(end),
    );
    final held = attendance.where((record) => record.classesHeld > 0);
    if (recent.isEmpty &&
        finished.isEmpty &&
        missed.isEmpty &&
        upcoming.isEmpty &&
        held.isEmpty) {
      return null;
    }
    return {
      'quizzes': [
        for (final attempt in recent.take(50))
          {
            'course': label(attempt.courseName, 'Other'),
            'title': label(attempt.title, 'Quiz'),
            'score': attempt.scorePercentage.round().clamp(0, 100),
          },
      ],
      'weakTopics': [
        for (final topic in topicAccuracy(
          recent,
        ).where((t) => t.accuracy < 60).take(30))
          label('${topic.course}: ${topic.topic}', 'General'),
      ],
      'finished': finished,
      'missed': missed,
      'upcoming': upcoming,
      'attendance': [
        for (final record in held.take(60))
          {
            'course': label(record.courseName, 'Other'),
            'percent': (record.classesAttended / record.classesHeld * 100)
                .round()
                .clamp(0, 100),
            'required': record.requiredPercentage.clamp(1, 100),
          },
      ],
    };
  }
}

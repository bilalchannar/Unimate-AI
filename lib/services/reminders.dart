import '../l10n/tr.dart';
import '../models/planner_task_model.dart';
import '../models/study_plan_model.dart';

/// How many hours before a deadline the student is reminded.
const deadlineHours = [24, 12, 6, 2, 1];
const classMinutes = 15;
const studyMinutes = 10;

/// Weekly classes are planned this far ahead. Opening the app plans further.
const _classDays = 28;

enum ReminderKind { deadline, lesson, study }

class Reminder {
  const Reminder({
    required this.kind,
    required this.subject,
    required this.at,
    required this.start,
    required this.describe,
    required this.body,
    required this.route,
  });

  final ReminderKind kind;

  /// What this reminds of. Several reminders can share one subject.
  final String subject;
  final DateTime at;
  final DateTime start;
  final String Function(Duration left) describe;
  final String body;

  /// The screen that opens when the notification is tapped.
  final String route;

  String get title => describe(start.difference(at));

  /// This reminder when it is shown only at [time], with the time then left.
  Reminder shownAt(DateTime time) => Reminder(
    kind: kind,
    subject: subject,
    at: time,
    start: start,
    describe: describe,
    body: body,
    route: route,
  );

  /// The same for the same reminder on every run, and small enough for Android.
  int get id {
    var hash = 7;
    for (final unit in '$subject@${at.millisecondsSinceEpoch}'.codeUnits) {
      hash = (hash * 31 + unit) & 0x3fffffff;
    }
    return hash;
  }
}

/// Every reminder due after [from], soonest first.
List<Reminder> buildReminders({
  required DateTime from,
  required Iterable<PlannerTaskModel> tasks,
  Iterable<StudyBlockModel> blocks = const [],
  bool deadlines = true,
  bool classes = false,
  bool study = false,
}) {
  final result = <Reminder>[];
  void add(Reminder reminder) {
    if (reminder.at.isAfter(from)) result.add(reminder);
  }

  if (deadlines) {
    for (final task in tasks) {
      if (task.taskType == 'Class' || task.isCompleted) continue;
      for (final hours in deadlineHours) {
        add(
          Reminder(
            kind: ReminderKind.deadline,
            subject: task.taskId,
            at: task.dueDate.subtract(Duration(hours: hours)),
            start: task.dueDate,
            describe: (left) => deadlineTitle(task.taskType, left),
            body: trJoin([
              task.title,
              if (task.courseCode.isNotEmpty) task.courseCode,
              trDate('EEE, MMM d', task.dueDate),
              trTime(task.dueDate),
            ]),
            route: '/planner',
          ),
        );
      }
    }
  }
  if (classes) {
    for (var day = 0; day < _classDays; day++) {
      final date = DateTime(from.year, from.month, from.day + day);
      for (final lesson in PlannerTaskModel.classesOn(date, tasks)) {
        add(
          Reminder(
            kind: ReminderKind.lesson,
            subject: '${lesson.taskId}/${PlannerTaskModel.dayKey(date)}',
            at: lesson.dueDate.subtract(const Duration(minutes: classMinutes)),
            start: lesson.dueDate,
            describe: (left) =>
                tr('Class in {n} minutes', {'n': _minutes(left)}),
            body: trJoin([lesson.title, trTime(lesson.dueDate)]),
            route: '/classes',
          ),
        );
      }
    }
  }
  if (study) {
    for (final block in blocks) {
      if (block.isCompleted) continue;
      add(
        Reminder(
          kind: ReminderKind.study,
          subject: '${block.blockId}/${block.date.millisecondsSinceEpoch}',
          at: block.date.subtract(const Duration(minutes: studyMinutes)),
          start: block.date,
          describe: (left) =>
              tr('Study time in {n} minutes', {'n': _minutes(left)}),
          body: trJoin([block.topic, block.courseCode, trTime(block.date)]),
          route: '/study-plan',
        ),
      );
    }
  }
  return result..sort((a, b) => a.at.compareTo(b.at));
}

int _minutes(Duration left) => (left.inSeconds / 60).ceil();

/// For example "Assignment due in 6 hours".
String deadlineTitle(String taskType, Duration left) {
  final minutes = _minutes(left);
  final days = (minutes / 60 / 24).round();
  final hours = (minutes / 60).round();
  final String time;
  if (minutes < 60) {
    time = minutes == 1 ? tr('1 minute') : tr('{n} minutes', {'n': minutes});
  } else if (hours >= 48) {
    time = tr('{n} days', {'n': days});
  } else {
    time = hours == 1 ? tr('1 hour') : tr('{n} hours', {'n': hours});
  }
  return tr('{type} due in {time}', {'type': tr(taskType), 'time': time});
}

/// Of the reminders missed since the last check, the latest for each subject
/// that has not started yet, saying how much time is left [now]. Used where
/// nothing runs while the app is closed.
List<Reminder> missedReminders(Iterable<Reminder> reminders, DateTime now) {
  final latest = <String, Reminder>{};
  for (final reminder in reminders) {
    if (!reminder.at.isAfter(now) && reminder.start.isAfter(now)) {
      latest[reminder.subject] = reminder;
    }
  }
  return [for (final reminder in latest.values) reminder.shownAt(now)];
}

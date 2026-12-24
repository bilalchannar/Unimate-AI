import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unimate_ai/models/planner_task_model.dart';
import 'package:unimate_ai/models/study_plan_model.dart';
import 'package:unimate_ai/services/app_preferences.dart';
import 'package:unimate_ai/services/notification_service.dart';
import 'package:unimate_ai/services/reminders.dart';

PlannerTaskModel task(
  String id,
  DateTime due, {
  String type = 'Assignment',
  bool done = false,
  bool weekly = false,
}) => PlannerTaskModel(
  taskId: id,
  title: 'Task $id',
  description: '',
  taskType: type,
  courseId: 'c',
  courseName: 'Computing',
  courseCode: 'CS101',
  dueDate: due,
  dueTime: '',
  priority: 'High',
  isCompleted: done,
  repeatsWeekly: weekly,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 8, 3, 10);

  group('which reminders there are', () {
    test('24, 12, 6, 2 and 1 hour before a deadline', () {
      final due = DateTime(2026, 8, 5, 23, 59);
      final reminders = buildReminders(from: now, tasks: [task('a', due)]);
      expect(
        [for (final r in reminders) due.difference(r.at).inHours],
        [24, 12, 6, 2, 1],
      );
      expect(
        [for (final r in reminders) r.title],
        [
          'Assignment due in 24 hours',
          'Assignment due in 12 hours',
          'Assignment due in 6 hours',
          'Assignment due in 2 hours',
          'Assignment due in 1 hour',
        ],
      );
      expect(reminders.first.body, 'Task a · CS101 · Wed, Aug 5 · 11:59 PM');
      expect({for (final r in reminders) r.id}.length, 5);
      expect(
        [
          for (final r in buildReminders(from: now, tasks: [task('a', due)]))
            r.id,
        ],
        [for (final r in reminders) r.id],
      );
    });

    test('only those still ahead, and none for finished work', () {
      final reminders = buildReminders(
        from: now,
        tasks: [
          task('soon', now.add(const Duration(hours: 5)), type: 'Quiz'),
          task('done', now.add(const Duration(days: 3)), done: true),
          task('late', now.subtract(const Duration(hours: 1))),
          task('exam', now.add(const Duration(minutes: 61)), type: 'Exam'),
        ],
      );
      expect(
        [for (final r in reminders) r.title],
        ['Exam due in 1 hour', 'Quiz due in 2 hours', 'Quiz due in 1 hour'],
      );
    });

    test('each kind can be turned off', () {
      final tasks = [
        task('a', now.add(const Duration(days: 2))),
        task('c', DateTime(2026, 8, 3, 14), type: 'Class', weekly: true),
      ];
      expect(
        buildReminders(from: now, tasks: tasks, deadlines: false),
        isEmpty,
      );
      final classes = buildReminders(
        from: now,
        tasks: tasks,
        deadlines: false,
        classes: true,
      );
      expect(
        [for (final r in classes) r.at],
        [
          for (final day in [3, 10, 17, 24]) DateTime(2026, 8, day, 13, 45),
        ],
      );
      expect(classes.first.title, 'Class in 15 minutes');
      final study = buildReminders(
        from: now,
        tasks: const [],
        study: true,
        blocks: [
          StudyBlockModel(
            blockId: 'b',
            courseId: 'c',
            courseName: 'Computing',
            courseCode: 'CS101',
            topic: 'Loops',
            date: DateTime(2026, 8, 3, 18),
            startTime: '6:00 PM',
            durationMinutes: 60,
            priority: 'High',
          ),
        ],
      );
      expect(study.single.at, DateTime(2026, 8, 3, 17, 50));
      expect(study.single.body, 'Loops · CS101 · 6:00 PM');
    });

    test('after a break only the latest reminder of each task is shown', () {
      final all = buildReminders(
        from: now,
        tasks: [
          task('a', now.add(const Duration(hours: 13))),
          task('b', now.add(const Duration(hours: 3))),
        ],
      );
      final later = now.add(const Duration(hours: 7, minutes: 30));
      expect(
        [for (final r in missedReminders(all, later)) r.title],
        // Six hours were left at 5 pm, and it is half past five now.
        ['Assignment due in 6 hours'],
      );
      expect(
        [
          for (final r in missedReminders(
            all,
            now.add(const Duration(hours: 1)),
          ))
            r.title,
        ],
        ['Assignment due in 12 hours', 'Assignment due in 2 hours'],
      );
    });
  });

  group('on an Android phone', () {
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final scheduled = <int, Map<Object?, Object?>>{};
    var exactAllowed = true;
    var writes = 0;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await AppPreferences.instance.load();
      scheduled.clear();
      exactAllowed = true;
      writes = 0;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            final arguments = call.arguments;
            switch (call.method) {
              case 'initialize':
              case 'areNotificationsEnabled':
                return true;
              case 'canScheduleExactNotifications':
                return exactAllowed;
              case 'zonedSchedule':
                writes++;
                scheduled[(arguments as Map)['id'] as int] = arguments;
              case 'cancel':
                scheduled.remove((arguments as Map)['id']);
              case 'cancelAll':
                scheduled.clear();
              case 'pendingNotificationRequests':
                return [for (final request in scheduled.values) request];
              case 'getNotificationAppLaunchDetails':
                return {'notificationLaunchedApp': false};
            }
            return null;
          });
    });

    test('reminders follow the planner and are cleared at sign-out', () async {
      final due = DateTime.now().add(const Duration(days: 3));
      ReminderSource? source = (
        owner: 'u',
        tasks: [task('a', due), task('b', due)],
        blocks: const <StudyBlockModel>[],
      );
      final service = NotificationService(
        load: () async => source,
        isWeb: false,
      );
      await service.initialize();
      await service.refresh();
      expect(scheduled.length, 10);
      final first = scheduled.values.first;
      expect(first['title'], 'Assignment due in 24 hours');
      expect(first['payload'], startsWith('/planner|'));
      // The phone gets the exact moment, whatever its time zone is.
      final at = due.subtract(const Duration(hours: 24)).toUtc();
      expect(first['timeZoneName'], 'Etc/UTC');
      expect(
        first['scheduledDateTime'],
        startsWith(at.toIso8601String().substring(0, 19)),
      );
      expect(
        (first['platformSpecifics'] as Map)['scheduleMode'],
        'exactAllowWhileIdle',
      );

      // Nothing changed, so nothing is scheduled again.
      writes = 0;
      await service.refresh();
      expect(writes, 0);

      // One task is finished, the other moves to a later day.
      final moved = due.add(const Duration(days: 1));
      source = (
        owner: 'u',
        tasks: [task('a', moved), task('b', due, done: true)],
        blocks: const <StudyBlockModel>[],
      );
      await service.refresh();
      expect(scheduled.length, 5);
      expect(writes, 5);

      // Without permission for exact alarms they still arrive, roughly on time.
      exactAllowed = false;
      await service.refresh();
      expect(scheduled.length, 5);
      expect(
        (scheduled.values.first['platformSpecifics'] as Map)['scheduleMode'],
        'inexactAllowWhileIdle',
      );

      await AppPreferences.instance.setDeadlineAlerts(false);
      await service.refresh();
      expect(scheduled, isEmpty);
      await AppPreferences.instance.setDeadlineAlerts(true);
      await service.refresh();
      expect(scheduled.length, 5);

      source = null;
      await service.refresh();
      expect(scheduled, isEmpty);
    });

    test('being offline keeps what is already scheduled', () async {
      var online = true;
      final service = NotificationService(
        load: () async => online
            ? (
                owner: 'u',
                tasks: [task('a', DateTime.now().add(const Duration(days: 3)))],
                blocks: const <StudyBlockModel>[],
              )
            : throw StateError('offline'),
        isWeb: false,
      );
      await service.initialize();
      await service.refresh();
      online = false;
      await service.refresh();
      expect(scheduled.length, 5);
    });
  });

  test('in a browser, a reminder missed while away shows on return', () async {
    final due = DateTime.now().add(const Duration(minutes: 90));
    SharedPreferences.setMockInitialValues({
      'remindersCheckedAt_u': DateTime.now()
          .subtract(const Duration(hours: 5))
          .millisecondsSinceEpoch,
    });
    final shown = <String>[];
    NotificationService service() => NotificationService(
      load: () async => (
        owner: 'u',
        tasks: [task('a', due)],
        blocks: const <StudyBlockModel>[],
      ),
      isWeb: true,
    )..onBanner = (reminders) => shown.addAll(reminders.map((r) => r.title));
    await service().refresh();
    expect(shown, ['Assignment due in 2 hours']);
    // It is not shown again, neither on the next check nor after a reload.
    await service().refresh();
    expect(shown.length, 1);
  });
}

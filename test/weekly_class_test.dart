import 'package:flutter_test/flutter_test.dart';
import 'package:unimate_ai/models/planner_task_model.dart';

PlannerTaskModel lesson(
  DateTime start, {
  bool weekly = true,
  List<String> skipped = const [],
  String type = 'Class',
}) => PlannerTaskModel(
  taskId: 'c',
  title: 'Physics',
  description: '',
  taskType: type,
  courseId: 'p',
  courseName: 'Physics',
  courseCode: 'PHY101',
  dueDate: start,
  dueTime: '',
  priority: 'Medium',
  repeatsWeekly: weekly,
  skippedDays: skipped,
);

void main() {
  final monday = DateTime(2026, 8, 3, 9, 30);

  test('a weekly class is held on its weekday, every week from its start', () {
    final physics = lesson(monday);
    expect(physics.startOn(DateTime(2026, 8, 3)), monday);
    expect(
      physics.startOn(DateTime(2026, 8, 10)),
      DateTime(2026, 8, 10, 9, 30),
    );
    // Also a year later and after a change to or from summer time.
    expect(physics.startOn(DateTime(2027, 8, 2)), DateTime(2027, 8, 2, 9, 30));
    expect(physics.startOn(DateTime(2026, 8, 4)), isNull);
    expect(physics.startOn(DateTime(2026, 7, 27)), isNull);
  });

  test('a class saved before weekly classes existed stays a single class', () {
    final saved = lesson(monday).toMap()..remove('repeatsWeekly');
    final old = PlannerTaskModel.fromMap('c', saved..remove('skippedDays'));
    expect(old.startOn(DateTime(2026, 8, 3)), monday);
    expect(old.startOn(DateTime(2026, 8, 10)), isNull);
  });

  test('one week can be left out, and this survives saving', () {
    final physics = lesson(monday, skipped: ['2026-08-10']);
    final saved = PlannerTaskModel.fromMap('c', physics.toMap());
    expect(saved.startOn(DateTime(2026, 8, 10)), isNull);
    expect(saved.startOn(DateTime(2026, 8, 17)), isNotNull);
    expect(lesson(monday, skipped: ['2026-08-03']).startOn(monday), isNull);
  });

  test("classesOn gives the day's classes in order of time", () {
    final day = DateTime(2026, 8, 17);
    final classes = PlannerTaskModel.classesOn(day, [
      lesson(monday.add(const Duration(hours: 4))),
      lesson(monday),
      lesson(monday, type: 'Exam'),
      lesson(DateTime(2026, 8, 17, 8), weekly: false),
    ]);
    expect([for (final c in classes) c.dueDate.hour], [8, 9, 13]);
  });

  test('classes overlap when they ever meet within the same hour', () {
    final weekly = lesson(monday);
    final threeWeeksOn = monday.add(const Duration(days: 21, minutes: 30));
    expect(weekly.overlaps(lesson(threeWeeksOn)), isTrue);
    expect(weekly.overlaps(lesson(threeWeeksOn, weekly: false)), isTrue);
    expect(lesson(threeWeeksOn, weekly: false).overlaps(weekly), isTrue);
    expect(lesson(threeWeeksOn).overlaps(weekly), isTrue);
    // One hour later, another weekday, or before the series begins.
    expect(
      weekly.overlaps(lesson(monday.add(const Duration(days: 7, hours: 1)))),
      isFalse,
    );
    expect(
      weekly.overlaps(lesson(monday.add(const Duration(days: 1)))),
      isFalse,
    );
    expect(
      weekly.overlaps(
        lesson(monday.subtract(const Duration(days: 7)), weekly: false),
      ),
      isFalse,
    );
    // A week that is left out is free for something else.
    expect(
      lesson(
        monday,
        skipped: ['2026-08-10'],
      ).overlaps(lesson(monday.add(const Duration(days: 7)), weekly: false)),
      isFalse,
    );
    expect(
      lesson(
        monday,
        skipped: ['2026-08-10'],
      ).overlaps(lesson(monday.add(const Duration(days: 7)))),
      isTrue,
    );
  });
}

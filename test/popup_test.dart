import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unimate_ai/l10n/urdu_calendar.dart';
import 'package:unimate_ai/services/app_preferences.dart';
import 'package:unimate_ai/theme/app_theme.dart';
import 'package:unimate_ai/widgets/app_dialog.dart';
import 'package:unimate_ai/widgets/app_dropdown.dart';
import 'package:unimate_ai/widgets/app_pickers.dart';
import 'package:unimate_ai/widgets/app_sheet.dart';
import 'package:unimate_ai/widgets/app_tile.dart';
import 'package:unimate_ai/widgets/empty_state_widget.dart';

/// Shows a button that runs [open], on a small phone.
Future<void> _start(
  WidgetTester tester,
  Future<void> Function(BuildContext context) open, {
  Size size = const Size(320, 568),
  bool urdu = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      locale: Locale(urdu ? 'ur' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ur')],
      localizationsDelegates: const [
        UrduCalendar.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => open(context),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppPreferences.instance.load();
  });

  testWidgets('a question answers true only for its main button', (
    tester,
  ) async {
    bool? answer;
    Future<void> ask(BuildContext context) async =>
        answer = await confirmAction(
          context,
          icon: Icons.delete_outline,
          title: 'Delete task?',
          message: 'It is gone for good.',
          action: 'Delete',
          isDanger: true,
        );
    await _start(tester, ask);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(answer, isFalse);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(answer, isFalse);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(answer, isTrue);
    expect(find.byType(QuestionDialog), findsNothing);
  });

  testWidgets('the calendar gives the day that was tapped or a shortcut', (
    tester,
  ) async {
    DateTime? day;
    final today = DateUtils.dateOnly(DateTime.now());
    final first = DateTime(today.year, today.month, 1);
    Future<void> pick(BuildContext context) async => day = await pickDate(
      context,
      initial: today,
      first: DateTime(2020),
      last: DateTime(2050),
    );
    // Tall enough to see the whole month at once.
    await _start(tester, pick, size: const Size(375, 812));
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(day, first);

    // A shortcut also moves the calendar back after another day was tapped.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CalendarDatePicker>(find.byType(CalendarDatePicker))
          .initialDate,
      today,
    );
    await tester.tap(find.text('Tomorrow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(day, DateUtils.addDaysToDate(today, 1));

    day = null;
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(day, isNull);
  });

  testWidgets('the calendar opens for a day before the first one on offer', (
    tester,
  ) async {
    DateTime? day;
    await _start(
      tester,
      (context) async => day = await pickDate(
        context,
        initial: DateTime(2020, 5, 17, 13),
        first: DateTime(2021),
        last: DateTime(2022),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Today'), findsNothing);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(day, DateTime(2020, 5, 17));
  });

  testWidgets('the calendar has Urdu letters above its days', (tester) async {
    await AppPreferences.instance.setLanguage('Urdu');
    await _start(
      tester,
      (context) => pickDate(
        context,
        initial: DateTime(2026, 12, 24),
        first: DateTime(2026, 12, 1),
        last: DateTime(2027, 12, 1),
      ),
      urdu: true,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('S'), findsNothing);
    // Thursday and Friday start with the same letter.
    expect(find.text('ج'), findsNWidgets(2));
    // Sunday comes first, which is on the right in Urdu.
    expect(
      tester.getCenter(find.text('ا')).dx,
      greaterThan(tester.getCenter(find.text('ہ')).dx),
    );
  });

  testWidgets('the time wheels, arrow keys and shortcuts set the time', (
    tester,
  ) async {
    TimeOfDay? time;
    Future<void> pick(BuildContext context) async => time = await pickTime(
      context,
      initial: const TimeOfDay(hour: 23, minute: 59),
      suggestions: const [
        TimeOfDay(hour: 0, minute: 0),
        TimeOfDay(hour: 14, minute: 30),
      ],
    );
    Future<TimeOfDay?> done() async {
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      return time;
    }

    await _start(tester, pick);
    expect(await done(), const TimeOfDay(hour: 23, minute: 59));

    for (final (label, expected) in const [
      ('12:00 AM', TimeOfDay(hour: 0, minute: 0)),
      ('2:30 PM', TimeOfDay(hour: 14, minute: 30)),
    ]) {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      expect(await done(), expected);
    }

    // The minute after 59 is 00, and the hour stays.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    Focus.of(tester.element(find.text('59').first)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    expect(await done(), const TimeOfDay(hour: 23, minute: 0));

    // Dragging with a mouse turns the wheel as well.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.text('PM'),
      const Offset(0, 60),
      kind: PointerDeviceKind.mouse,
    );
    expect(await done(), const TimeOfDay(hour: 11, minute: 59));
  });

  testWidgets('a long form keeps its buttons in view in Urdu', (tester) async {
    await AppPreferences.instance.setLanguage('Urdu');
    var saved = false;
    await _start(
      tester,
      (context) => showDialog<void>(
        context: context,
        builder: (context) => AppDialog(
          icon: Icons.edit_outlined,
          title: 'A long title that needs more than one line on a phone',
          subtitle: 'And an explanation under it that is long as well',
          action: 'A very long label for the main button',
          onAction: () => saved = true,
          child: Column(
            children: [
              for (var i = 0; i < 12; i++) TextField(key: ValueKey(i)),
              Row(
                children: [
                  for (final value in ['Dec 30, 2026', '11:59 PM'])
                    Expanded(
                      child: PickerField(
                        icon: Icons.schedule,
                        label: 'Time',
                        value: value,
                        onTap: () {},
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      urdu: true,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('A very long label for the main button'));
    expect(saved, isTrue);
  });

  testWidgets('a long list in a panel scrolls to its last choice', (
    tester,
  ) async {
    int? chosen;
    await _start(
      tester,
      (context) async => chosen = await showAppSheet<int>(
        context,
        title: 'Choose a course',
        children: (context) => [
          for (var i = 0; i < 30; i++)
            AppTile(
              icon: Icons.book_outlined,
              title: 'Course $i',
              onTap: () => Navigator.pop(context, i),
            ),
        ],
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Course 29'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Course 29'));
    await tester.pumpAndSettle();
    expect(chosen, 29);
  });

  testWidgets('a dropdown marks the choice that was made', (tester) async {
    String? chosen;
    await _start(
      tester,
      (context) => showDialog<void>(
        context: context,
        builder: (_) => AppDialog(
          icon: Icons.flag_outlined,
          title: 'Priority',
          child: AppDropdown<String>(
            value: 'Low',
            options: const ['High', 'Medium', 'Low'],
            textOf: (option) => option,
            onChanged: (value) => chosen = value,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Low'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('High').last);
    await tester.pumpAndSettle();
    expect(chosen, 'High');
    await tester.tap(find.text('High'));
    await tester.pumpAndSettle();
    final row = find.ancestor(
      of: find.byIcon(Icons.check_rounded),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(of: row.first, matching: find.text('High')),
      findsOneWidget,
    );
  });

  testWidgets('a failed list shows a small card with a retry button', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Center(
            child: EmptyStateWidget.failed(
              message: 'Could not load.',
              onRetry: () => retries++,
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(EmptyStateWidget)).height, lessThan(260));
    await tester.tap(find.text('Try again'));
    expect(retries, 1);
  });
}

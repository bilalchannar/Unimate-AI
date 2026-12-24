import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unimate_ai/services/app_preferences.dart';
import 'package:unimate_ai/models/attendance_model.dart';
import 'package:unimate_ai/services/study_plan_service.dart';
import 'package:unimate_ai/views/quiz_screen.dart';
import 'package:unimate_ai/views/settings_screen.dart';
import 'package:unimate_ai/widgets/app_dialog.dart';
import 'package:unimate_ai/widgets/main_bottom_navigation.dart';

void main() {
  test('attendance is exact at thresholds including unreachable perfect attendance', () {
    for (var held = 1; held <= 30; held++) {
      for (var present = 0; present <= held; present++) {
        for (final target in [1, 67, 75, 80, 99, 100]) {
          final a = AttendanceCalculations.calculate(
            held: held,
            attended: present,
            requiredPercent: target,
          );
          final n = a.classesToRecover;
          if (target == 100 && held > present) {
            expect(n, -1);
            continue;
          }
          expect(100 * (present + n) >= target * (held + n), true);
          if (n > 0) {
            expect(100 * (present + n - 1) < target * (held + n - 1), true);
          }
          if (n == 0) {
            expect(100 * present >= target * (held + a.allowedAbsences), true);
            expect(
              100 * present < target * (held + a.allowedAbsences + 1),
              true,
            );
          }
        }
      }
    }
  });
  test('timer uses elapsed time after a pause and stops at zero', () {
    final start = DateTime(2026);
    expect(
      quizSecondsLeft(60, start, start.add(const Duration(seconds: 45))),
      15,
    );
    expect(
      quizSecondsLeft(60, start, start.add(const Duration(minutes: 2))),
      0,
    );
  });
  test('40 future study slots avoid overlapping classes and each other', () {
    final now = DateTime(2026, 1, 4, 22);
    final busy = DateTime(2026, 1, 5, 9, 30);
    final slots = studySlots(now, [busy], 40);
    expect(slots.toSet().length, 40);
    expect(
      slots.every(
        (d) => d.isAfter(now) && d.difference(busy).inMinutes.abs() >= 60,
      ),
      true,
    );
  });
  testWidgets(
    'settings controls, narrow layout, persistence and logout cancellation',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = AppPreferences.instance;
      await prefs.load();
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final router = GoRouter(
        initialLocation: '/settings',
        routes: [
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<MainBottomNavigation>(find.byType(MainBottomNavigation))
            .selectedIndex,
        4,
      );
      for (final name in ['Dark', 'Light', 'Dark']) {
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        expect(
          prefs.themeMode,
          name == 'Dark' ? ThemeMode.dark : ThemeMode.light,
        );
      }
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(find.byType(Switch).at(i));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(Switch).at(i));
        await tester.pumpAndSettle();
      }
      await tester.scrollUntilVisible(
        find.text('App language'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('App language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Roman Urdu'));
      await tester.pumpAndSettle();
      await prefs.load();
      expect(prefs.language, 'Roman Urdu');
      expect(prefs.deadlineAlerts, false);
      expect(prefs.studyPlanNudges, true);
      expect(prefs.themeMode, ThemeMode.dark);
      await tester.scrollUntilVisible(
        find.text('Log out'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionDialog), findsOneWidget);
      // The screen now speaks the language that was just chosen.
      await tester.tap(find.text('Cancel karein'));
      await tester.pumpAndSettle();
      expect(find.byType(QuestionDialog), findsNothing);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    },
  );
}

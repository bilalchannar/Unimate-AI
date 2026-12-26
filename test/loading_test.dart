import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:unimate_ai/app.dart';
import 'package:unimate_ai/config/supabase_config.dart';
import 'package:unimate_ai/controllers/auth_controller.dart';
import 'package:unimate_ai/controllers/dashboard_controller.dart';
import 'package:unimate_ai/services/account_service.dart';
import 'package:unimate_ai/services/planner_service.dart';
import 'package:unimate_ai/services/student_store.dart';
import 'package:unimate_ai/services/study_plan_service.dart';
import 'package:unimate_ai/theme/app_theme.dart';
import 'package:unimate_ai/views/course_detail_screen.dart';
import 'package:unimate_ai/views/quiz_screen.dart';
import 'package:unimate_ai/views/resources_screen.dart';

import 'fake_supabase.dart';

void main() {
  late FakeSupabase server;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    server = await FakeSupabase.start();
  });
  tearDownAll(() => server.close());

  Map<String, dynamic> date(DateTime value) => {
    '_date': value.toUtc().toIso8601String(),
  };

  setUp(() async {
    server.delay = Duration.zero;
    server
      ..isSilent = false
      ..isOffline = false;
    server.records
      ..clear()
      ..['students'] = {
        FakeSupabase.uid: {
          'uid': FakeSupabase.uid,
          'fullName': 'Ali Khan',
          'email': 'student@example.com',
          'currentSemester': '5th Semester',
          'photoPath': '${FakeSupabase.uid}/profile/avatar.png',
          'profileCompleted': true,
        },
      }
      ..['courses'] = {
        for (var i = 0; i < 10; i++)
          'c$i': {
            'courseName': 'Course $i',
            'courseCode': 'CS$i',
            'creditHours': 3,
          },
      };
  });

  /// Draws the screen until every answer has arrived. Call it in runAsync.
  Future<void> settle(WidgetTester tester) async {
    for (var quiet = 0, i = 0; quiet < 5 && i < 300; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await tester.pump();
      final isDone =
          server.isIdle && !tester.any(find.byType(CircularProgressIndicator));
      quiet = isDone ? quiet + 1 : 0;
    }
  }

  /// Opens [screen] and lets its requests finish.
  Future<void> open(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (context, state) => screen)],
    );
    addTearDown(router.dispose);
    await tester.runAsync(() async {
      await server.signIn();
      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      );
      await settle(tester);
    });
  }

  /// How many widgets are built again while [action] runs.
  Future<int> rebuilt(Future<void> Function() action) async {
    var count = 0;
    debugOnRebuildDirtyWidget = (_, _) => count++;
    await action();
    debugOnRebuildDirtyWidget = null;
    return count;
  }

  test('course checks only request one ID in the signed-in account', () async {
    await server.signIn();
    final courses = StudentStore.instance.collection('courses');
    expect(await courses.where('courseCode', isEqualTo: 'CS0').firstId(), 'c0');
    expect(server.lastQuery['select'], 'record_id');
    expect(server.lastQuery['limit'], '1');
    expect(server.lastQuery['payload->>courseCode'], 'eq.CS0');
    expect(server.lastQuery['owner_id'], 'eq.${FakeSupabase.uid}');
    await StudentStore.instance
        .collection('resources')
        .firstId(
          matching: {
            'courseId': 'c0',
            'fileName': 'Week 1.pdf',
            'fileSize': 200,
          },
        );
    expect(server.lastQuery['payload->>fileName'], 'eq.Week 1.pdf');
    expect(server.lastQuery['payload->>fileSize'], 'eq.200');
    expect(server.lastQuery['payload->>courseId'], 'eq.c0');
    server.records['courses']!.clear();
    expect(await courses.firstId(), isNull);
  });

  test('the dashboard asks for everything at once', () async {
    await server.signIn();
    server
      ..delay = const Duration(milliseconds: 100)
      ..forgetRequests();
    final watch = Stopwatch()..start();
    final dashboard = DashboardController();
    await dashboard.load();
    debugPrint(
      'MEASURE dashboard: ${server.requests.length} requests, '
      '${server.atOnce} at once, ${watch.elapsedMilliseconds} ms',
    );
    expect(dashboard.studentProfile?.fullName, 'Ali Khan');
    expect(dashboard.warning, isNull);
    expect(server.requests, hasLength(5));
    expect(server.atOnce, 5);
  });

  test('a hanging connection ends with a message', () async {
    expect(SupabaseConfig.records.requestTimeout, isNotNull);
    await server.signIn();
    server.isSilent = true;
    final dashboard = DashboardController();
    await dashboard.load().timeout(const Duration(seconds: 20));
    expect(dashboard.errorMessage, isNotNull);
    expect(dashboard.isLoading, isFalse);
  });

  test('only the profile screen asks for the photo, and only once', () async {
    await server.signIn();
    server.forgetRequests();
    final auth = AuthController();
    await auth.loadCurrentStudentProfile();
    expect(server.requests, ['GET students']);
    final first = await auth.loadCurrentStudentProfile(withPhoto: true);
    final second = await auth.loadCurrentStudentProfile(withPhoto: true);
    expect(first!.profilePhotoUrl, isNotEmpty);
    expect(second!.profilePhotoUrl, first.profilePhotoUrl);
    expect(server.requests.where((r) => r == 'POST sign'), hasLength(1));
  });

  test('the newest study plan is loaded without the older ones', () async {
    server.records['study_plans'] = {
      for (var i = 0; i < 30; i++)
        'plan$i': {
          'availableHoursPerWeek': i,
          'generatedAt': date(DateTime(2026, 1, (i * 7) % 30 + 1)),
        },
    };
    await server.signIn();
    server.forgetRequests();
    final plan = await StudyPlanService().getLatestPlan();
    expect(plan!.generatedAt, DateTime(2026, 1, 30));
    expect(server.requests, ['GET study_plans']);
    server.records.remove('study_plans');
    expect(await StudyPlanService().getLatestPlan(), isNull);
  });

  test('long lists are loaded page by page and completely', () async {
    server.records['planner_tasks'] = {
      for (var i = 0; i < 450; i++)
        't${'$i'.padLeft(4, '0')}': {
          'title': 'Task $i',
          'taskType': 'Assignment',
          'dueDate': date(DateTime(2027, 1, 1, 0, i)),
        },
    };
    await server.signIn();
    server.forgetRequests();
    final tasks = await PlannerService().getTasks();
    expect(tasks.map((task) => task.title).toSet(), hasLength(450));
    expect(server.requests, hasLength(3));
  });

  test('signing out works without a connection', () async {
    await server.signIn();
    server.isOffline = true;
    AccountService.passwordRecovery = true;
    await AccountService().signOut();
    expect(AccountService.passwordRecovery, isFalse);
    expect(Supabase.instance.client.auth.currentUser, isNull);
  });

  testWidgets('a failed start can be tried again', (tester) async {
    var tries = 0;
    await tester.pumpWidget(StartupErrorApp(onRetry: () => tries++));
    expect(
      find.text('UniMate could not start. Please try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    expect(tries, 1);
  });

  test('starting Supabase a second time changes nothing', () async {
    final client = Supabase.instance.client;
    await SupabaseConfig.initialize();
    expect(Supabase.instance.client, same(client));
  });

  testWidgets('only the files on screen are drawn', (tester) async {
    server.records['resources'] = {
      for (var i = 0; i < 1000; i++)
        'r$i': {
          'courseId': 'c${i % 10}',
          'title': 'File ${'$i'.padLeft(4, '0')}',
          'fileName': 'file$i.pdf',
          'fileType': 'PDF',
          'fileSize': 2048,
        },
    };
    await open(tester, const ResourcesScreen());
    final cards = find.byTooltip('Resource options', skipOffstage: false);
    final watch = Stopwatch()..start();
    await tester.enterText(find.byType(TextField), 'file');
    await tester.pump();
    debugPrint(
      'MEASURE resources: ${cards.evaluate().length} of 1000 cards drawn, '
      '${watch.elapsedMilliseconds} ms for a search',
    );
    expect(cards.evaluate().length, inInclusiveRange(5, 40));
    // A search still finds a file far down the list.
    await tester.enterText(find.byType(TextField), 'file999');
    await tester.pump();
    expect(find.text('File 0999'), findsOneWidget);
    expect(find.text('Course 9'), findsOneWidget);
    expect(find.text('Course 1'), findsNothing);
  });

  testWidgets('a tab of a course is not loaded again on a rebuild', (
    tester,
  ) async {
    await open(tester, const CourseDetailScreen(courseId: 'c1'));
    expect(find.text('Course 1'), findsWidgets);
    server.forgetRequests();
    await tester.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        tester.element(find.byType(CourseDetailScreen)).markNeedsBuild();
        await settle(tester);
      }
    });
    debugPrint(
      'MEASURE course: ${server.requests.length} requests for 3 rebuilds',
    );
    expect(server.requests, isEmpty);
    // Something was saved, so the tab shows what is there now.
    await tester.runAsync(() async {
      StudentStore.changed.value++;
      await settle(tester);
    });
    expect(server.requests, ['GET resources']);
  });

  testWidgets('the quiz clock does not draw the whole quiz again', (
    tester,
  ) async {
    server.records['quizzes'] = {
      'q1': {
        'title': 'Cells',
        'durationMinutes': 5,
        'questions': [
          for (var i = 0; i < 20; i++)
            {
              'questionText': 'Question $i',
              'options': ['A', 'B', 'C', 'D'],
              'correctAnswer': 0,
            },
        ],
      },
    };
    await open(tester, const QuizScreen(quizId: 'q1'));
    final clock = find.textContaining(RegExp(r'^0[45]:\d\d$'));
    final before = tester.widget<Text>(clock).data;
    final count = await rebuilt(() async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1500)),
      );
      await tester.pump();
    });
    debugPrint('MEASURE quiz: $count widgets built again for a tick');
    expect(tester.widget<Text>(clock).data, isNot(before));
    expect(count, lessThan(10));
    // Answering still works, and closing the screen stops the clock.
    await tester.tap(find.text('B').first);
    await tester.pump();
    expect(find.byIcon(Icons.check), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:unimate_ai/models/ai_material_model.dart';
import 'package:unimate_ai/models/attendance_model.dart';
import 'package:unimate_ai/models/course_model.dart';
import 'package:unimate_ai/models/planner_task_model.dart';
import 'package:unimate_ai/models/quiz_model.dart';
import 'package:unimate_ai/models/student_plan.dart';
import 'package:unimate_ai/routes/app_routes.dart';
import 'package:unimate_ai/services/pdf_export.dart';
import 'package:unimate_ai/services/plan_service.dart';
import 'package:unimate_ai/services/resource_service.dart';
import 'package:unimate_ai/services/weekly_report_service.dart';
import 'package:unimate_ai/theme/app_theme.dart';
import 'package:unimate_ai/views/plans_screen.dart';
import 'package:unimate_ai/widgets/plan_prompt.dart';
import 'package:unimate_ai/widgets/save_pdf_button.dart';

import 'fake_supabase.dart';

Map<String, dynamic> _offer(
  String id,
  int rank,
  int month,
  int semester,
  List<int> limits,
) => {
  'id': id,
  'rank': rank,
  'month_price': month,
  'semester_price': semester,
  'tutor': limits[0],
  'materials': limits[1],
  'study_plans': limits[2],
  'reports': limits[3],
  'pdf_pages': limits[4],
  'quiz_questions': limits[5],
  'storage_mb': limits[6],
  'pdf_export': rank > 0,
};

/// What supabase/plans.sql answers.
Map<String, dynamic> planData(String plan, {int storage = 0}) => {
  'plan': plan,
  'endsAt': plan == 'free' ? null : '2027-01-20T10:00:00+00:00',
  'periodEnds': '2027-01-20T10:00:00+00:00',
  'usage': {'tutor': 12},
  'storageUsed': storage,
  'plans': [
    _offer('free', 0, 0, 0, [50, 3, 2, 0, 20, 10, 50]),
    _offer('plus', 1, 299, 1199, [150, 15, 10, 0, 60, 20, 500]),
    _offer('pro', 2, 699, 2799, [400, 30, 20, 5, 100, 20, 2048]),
  ],
};

final class _File extends PlatformFile {
  _File(this.name, this.bytes);
  @override
  final String name;
  final Uint8List bytes;
  @override
  Uri get uri => Uri.file('/a.pdf');
  @override
  Future<int?> length() async => bytes.length;
  @override
  Future<Uint8List> readAsBytes() async => bytes;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Service implements PlanService {
  _Service(this.plan, {this.available = true, this.arrives = 0});
  String? plan;
  final bool available;

  /// How many questions about the payment are answered with "not yet".
  int arrives;
  bool isPaid = false;
  final orders = <String>[];
  int asked = 0;

  @override
  Future<StudentPlan?> load() async =>
      plan == null ? null : StudentPlan.fromMap(planData(plan!));
  @override
  Future<({bool available, bool isTest})> payments() async =>
      (available: available, isTest: available);
  @override
  Future<Uri> checkout(
    PlanOffer offer, {
    required int months,
    required bool isWeb,
  }) async {
    orders.add('${offer.id} $months');
    throw StateError(
      'Your earlier payment has arrived. Your plan is active now.',
    );
  }

  @override
  Future<String?> confirm() async {
    asked++;
    if (!isPaid || asked <= arrives) return null;
    isPaid = false;
    return plan = 'plus';
  }
}

void main() {
  late FakeSupabase server;
  setUpAll(() async => server = await FakeSupabase.start());
  tearDownAll(() => server.close());

  Future<void> show(
    WidgetTester tester,
    Widget screen, {
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(400, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => screen),
        GoRoute(
          path: AppRoutes.plans,
          builder: (_, _) => const Scaffold(body: Text('PLANS SCREEN')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    if (settle) await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  group('the database answer', () {
    test('is read, and a database without plans allows everything', () async {
      await server.signIn();
      server.plan = null;
      expect(await const PlanService().load(), isNull);
      server.plan = planData('plus', storage: 1024);
      final plan = (await const PlanService().load())!;
      expect(plan.offer.name, 'Plus');
      expect((plan.used('tutor'), plan.used('materials')), (12, 0));
      expect(plan.offers.map((offer) => offer.saving), [0, 20, 20]);
      expect(plan.hasSpaceFor(500 * 1024 * 1024 - 1024), isTrue);
      expect(plan.hasSpaceFor(500 * 1024 * 1024), isFalse);
      expect(plan.endsAt!.toUtc(), DateTime.utc(2027, 1, 20, 10));
    });

    test('stops an upload that does not fit before it is sent', () async {
      await server.signIn();
      server.plan = planData('free', storage: 50 * 1024 * 1024);
      server.forgetRequests();
      final file = _File('a.pdf', utf8.encode('%PDF-1.4 test'));
      final course = CourseModel.fromMap('c1', const {'courseName': 'Physics'});
      await expectLater(
        ResourceService().upload(
          file: file,
          course: course,
          onProgress: (_) {},
        ),
        throwsA(isA<PlanLimitError>()),
      );
      expect(server.requests.where((r) => r.startsWith('POST')), [
        'POST my_plan',
      ]);
    });
  });

  group('the plans screen', () {
    testWidgets('shows what is used and all plans with their prices', (
      tester,
    ) async {
      final service = _Service('free');
      await show(tester, PlansScreen(service: service));
      expect(find.text('You are on Free'), findsOneWidget);
      expect(find.text('12 of 50'), findsOneWidget);
      expect(find.text('Rs 299'), findsOneWidget);
      expect(find.text('Rs 699'), findsOneWidget);
      expect(find.text('Popular'), findsOneWidget);
      expect(find.text('Your plan'), findsOneWidget);
      expect(find.textContaining('Test mode'), findsOneWidget);
      await tester.tap(find.text('Semester, save 20%'));
      await tester.pump();
      expect(find.text('Rs 1,199'), findsOneWidget);
      expect(find.text('Rs 2,799'), findsOneWidget);
      await tester.tap(find.text('Choose Plus'));
      await tester.pumpAndSettle();
      expect(service.orders, ['plus 5']);
      expect(
        find.textContaining('earlier payment has arrived'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('says what happens to the days left when moving up', (
      tester,
    ) async {
      await show(tester, PlansScreen(service: _Service('plus')));
      expect(find.text('Extend Plus'), findsOneWidget);
      expect(find.text('Choose Pro'), findsOneWidget);
      expect(find.textContaining('What is left of Plus'), findsOneWidget);
    });

    testWidgets('offers no smaller plan, and extends the own one', (
      tester,
    ) async {
      await show(tester, PlansScreen(service: _Service('pro')));
      expect(find.text('Choose Plus'), findsNothing);
      expect(find.text('Extend Pro'), findsOneWidget);
      expect(find.textContaining('Active until'), findsOneWidget);
    });

    testWidgets('waits for a payment and then shows the new plan', (
      tester,
    ) async {
      final service = _Service('free', arrives: 1)..isPaid = true;
      await show(
        tester,
        PlansScreen(payment: 'done', service: service),
        settle: false,
      );
      expect(find.text('Checking your payment…'), findsOneWidget);
      expect(find.text('You are on Free'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('You are on Plus'), findsOneWidget);
      expect(find.textContaining('Payment received'), findsOneWidget);
      expect(find.text('Checking your payment…'), findsNothing);
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('never starts a plan just because the student came back', (
      tester,
    ) async {
      final service = _Service('free');
      await show(tester, PlansScreen(payment: 'done', service: service));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(seconds: 3));
      }
      await tester.pumpAndSettle();
      expect(service.asked, 5);
      expect(find.text('You are on Free'), findsOneWidget);
      expect(find.text('Check again'), findsOneWidget);
    });

    testWidgets('says when plans or payments are not set up', (tester) async {
      await show(
        tester,
        PlansScreen(
          key: UniqueKey(),
          service: _Service('free', available: false),
        ),
      );
      expect(find.textContaining('cannot be bought here'), findsOneWidget);
      await show(
        tester,
        PlansScreen(key: UniqueKey(), service: _Service(null)),
      );
      expect(
        find.textContaining('Plans are not available yet'),
        findsOneWidget,
      );
    });
  });

  testWidgets('a reached limit offers the plans, another problem does not', (
    tester,
  ) async {
    Object error = PlanLimitError(
      'This PDF has more pages than your plan allows.',
    );
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showProblem(context, error, 'Fallback.'),
            child: const Text('Try'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Try'));
    await tester.pumpAndSettle();
    expect(find.textContaining('more pages'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    for (final (problem, text) in [
      (StateError('Sign in again.'), 'Sign in again.'),
      (Exception('x'), 'Fallback.'),
    ]) {
      error = problem;
      await tester.tap(find.text('Try'));
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      expect(find.text('See plans'), findsNothing);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    }
    error = PlanLimitError('Limit.');
    await tester.tap(find.text('Try'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See plans'));
    await tester.pumpAndSettle();
    expect(find.text('PLANS SCREEN'), findsOneWidget);
  });

  testWidgets('notes become a PDF, also in Urdu and with formulas', (
    tester,
  ) async {
    final topic = MaterialTopicNotes(
      title: 'توانائی',
      points: [
        'The energy is \$E = mc^2\$ for **every** mass.',
        for (var i = 0; i < 30; i++) 'روشنی کی رفتار مستقل ہے۔ $i',
        'Long text. ' * 700,
      ],
      definitions: const [
        MaterialDefinition(term: 'c', definition: 'Speed of light'),
      ],
    );
    final result = AiMaterialResult(
      documentTitle: 'Physics',
      courseId: 'c1',
      courseName: 'Physics',
      resourceName: 'unit.pdf',
      readingMinutes: 1,
      shortSummary: '',
      detailedSummary: '',
      keyPoints: const [],
      definitions: const [],
      shortNotes: const [],
      detailedNotes: [topic],
    );
    late BuildContext context;
    await show(
      tester,
      Scaffold(
        body: Builder(
          builder: (inner) {
            context = inner;
            return const Text('Screen');
          },
        ),
      ),
    );
    late Uint8List bytes;
    await tester.runAsync(() async {
      final building = PdfExport.build(
        context,
        title: 'Physics',
        blocks: notesPages(result, 'Detailed'),
      );
      await tester.pump();
      await tester.pump();
      bytes = await building;
    });
    await tester.pump();
    final text = latin1.decode(bytes);
    expect(text, startsWith('%PDF-'));
    expect(text.trimRight(), endsWith('%%EOF'));
    final pages = RegExp(r'/Type\s*/Page\b').allMatches(text).length;
    expect(pages, greaterThan(2));
    // Nothing of it stays behind on the screen.
    expect(find.byType(RepaintBoundary).evaluate().length, lessThan(12));
    expect(tester.takeException(), isNull);
  });

  test('the weekly report looks at the last and the next seven days', () {
    final now = DateTime(2026, 12, 26, 12);
    PlannerTaskModel task(String title, int days, {bool done = false}) =>
        PlannerTaskModel.fromMap(title, {
          'title': title,
          'taskType': title == 'Lecture' ? 'Class' : 'Assignment',
          'courseName': 'Physics',
          'dueDate': now.add(Duration(days: days)),
          'isCompleted': done,
        });
    QuizAttemptModel attempt(int daysAgo) => QuizAttemptModel.fromAnswers(
      quizId: 'q',
      title: 'Cells',
      courseId: 'c1',
      courseName: 'Physics',
      questions: const [
        QuizQuestionModel(
          questionId: '1',
          questionText: '?',
          options: ['a', 'b', 'c', 'd'],
          correctAnswer: 0,
          explanation: '',
          topic: 'Light',
        ),
      ],
      answers: const [1],
      startedAt: now,
      submittedAt: now.subtract(Duration(days: daysAgo)),
    );
    final week = WeeklyReportService.weekOf(
      now,
      [attempt(1), attempt(9)],
      [
        task('Old', -9),
        task('Missed', -2),
        task('Done', -1, done: true),
        task('Lecture', 1),
        task('Next', 3),
        task('Later', 12),
      ],
      const [
        AttendanceModel(
          courseId: 'c1',
          courseName: 'Physics',
          courseCode: 'P',
          classesHeld: 10,
          classesAttended: 7,
          requiredPercentage: 75,
        ),
      ],
    )!;
    List titles(String key) => [
      for (final item in week[key] as List) item['title'],
    ];
    expect(titles('quizzes'), ['Cells']);
    expect(titles('missed'), ['Missed']);
    expect(titles('finished'), ['Done']);
    expect(titles('upcoming'), ['Next']);
    expect(week['weakTopics'], ['Physics: Light']);
    expect((week['attendance'] as List).single['percent'], 70);
    expect(WeeklyReportService.weekOf(now, [attempt(9)], [], const []), isNull);
    expect(WeeklyReportService.mondayOf(now), DateTime(2026, 12, 21));
    expect(
      WeeklyReportService.mondayOf(DateTime(2026, 12, 27)),
      DateTime(2026, 12, 21),
    );
  });
}

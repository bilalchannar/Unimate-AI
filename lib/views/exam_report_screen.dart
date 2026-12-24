import '../l10n/tr.dart';
import '../widgets/icon_label.dart';
import '../widgets/semester_label.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/material.dart';

import '../controllers/courses_controller.dart';
import '../controllers/quiz_controller.dart';
import '../models/course_model.dart';
import '../models/quiz_model.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/name_text.dart';

class ExamReportScreen extends StatefulWidget {
  const ExamReportScreen({super.key});
  @override
  State<ExamReportScreen> createState() => _ExamReportScreenState();
}

class _ExamReportScreenState extends State<ExamReportScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _coursesController = CoursesController();
  final _quizController = QuizController();
  List<CourseModel> _courses = [];
  List<QuizAttemptModel> _attempts = [];
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Future.wait([
      _coursesController.load(),
      _quizController.loadAttempts(),
    ]);
    _courses = _coursesController.courses;
    _attempts = _quizController.attempts;
    if (mounted) setState(() => _loading = false);
  }

  double? get _readiness => examReadiness(_attempts);
  @override
  Widget build(BuildContext context) {
    final readiness = _readiness;
    return Scaffold(
      backgroundColor: _colors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _brandHeader(),
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(color: _colors.primary),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      children: [
                        Text(tr('EXAM PREPARATION'), style: _eyebrow),
                        const SizedBox(height: 4),
                        Text(tr('Exam Preparation Report'), style: _title),
                        const SizedBox(height: 2),
                        Text(
                          tr('Your readiness for the upcoming finals.'),
                          style: _subtitle,
                        ),
                        const SizedBox(height: 15),
                        _readinessCard(readiness),
                        const SizedBox(height: 16),
                        Text(tr('Topic snapshot'), style: _section),
                        const SizedBox(height: 8),
                        _topicSnapshot(),
                        const SizedBox(height: 17),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                tr('Course preparation'),
                                style: _section,
                              ),
                            ),
                            Text(
                              trCount(
                                _courses.length,
                                '{n} course',
                                '{n} courses',
                              ),
                              style: TextStyle(
                                color: _colors.secondaryText,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_courses.isEmpty)
                          _empty(
                            tr(
                              'Add courses and complete quizzes to build your preparation report.',
                            ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _courses.map(_courseCard).toList(),
                          ),
                      ],
                    ),
            ),
            const MainBottomNavigation(selectedIndex: 2),
          ],
        ),
      ),
    );
  }

  Widget _brandHeader() => Container(
    height: 64,
    padding: const EdgeInsets.symmetric(horizontal: 20),
    decoration: BoxDecoration(
      color: _colors.surface,
      border: Border(bottom: BorderSide(color: _colors.divider)),
    ),
    child: Row(
      children: [
        const UniMateLogo(),
        const SizedBox(width: 9),
        const UniMateWordmark(),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _colors.tint,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                color: _colors.primary,
                size: 13,
              ),
              SizedBox(width: 5),
              SemesterLabel(),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _readinessCard(double? readiness) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card(),
    child: Column(
      children: [
        Row(
          children: [
            _ReadinessRing(value: readiness),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Overall readiness'),
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (readiness == null)
                    Text(
                      tr('Insufficient quiz data'),
                      style: TextStyle(
                        color: _colors.secondaryText,
                        fontSize: 11,
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: readiness >= 70
                            ? _colors.pick(0xFFF0FDF4, 0xFF12301F)
                            : _colors.pick(0xFFFFF7ED, 0xFF33260F),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconLabel.dot(
                        readiness >= 70
                            ? tr('On track')
                            : tr('Needs attention'),
                        style: TextStyle(
                          color: readiness >= 70
                              ? _colors.success
                              : _colors.pick(0xFFB45309, 0xFFFBBF24),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    readiness == null
                        ? tr('Complete a quiz to calculate readiness.')
                        : tr('Based on submitted quiz results.'),
                    style: TextStyle(
                      color: _colors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1, color: _colors.border),
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                tr('Quiz accuracy'),
                style: TextStyle(
                  color: _colors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              readiness == null ? '—' : '${readiness.round()}%',
              style: TextStyle(
                color: _colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        LinearProgressIndicator(
          value: (readiness ?? 0) / 100,
          color: _colors.primary,
          backgroundColor: _colors.track,
          minHeight: 5,
          borderRadius: BorderRadius.circular(5),
        ),
        const SizedBox(height: 5),
        Text(
          tr('{n} quiz attempts · syllabus completion data unavailable', {
            'n': _attempts.length,
          }),
          style: TextStyle(color: _colors.secondaryText, fontSize: 10),
        ),
      ],
    ),
  );

  Widget _topicSnapshot() {
    final counts = <String, List<int>>{};
    for (final attempt in _attempts) {
      for (var i = 0; i < attempt.questions.length; i++) {
        final topic = attempt.questions[i].topic;
        if (topic.isEmpty) continue;
        final value = counts.putIfAbsent(topic, () => [0, 0]);
        value[1]++;
        if (i < attempt.answers.length &&
            attempt.answers[i] == attempt.questions[i].correctAnswer) {
          value[0]++;
        }
      }
    }
    if (counts.isEmpty) {
      return _empty(tr('Topic performance will appear after your first quiz.'));
    }
    final topics =
        counts.entries
            .map((entry) => (entry.key, entry.value[0] / entry.value[1] * 100))
            .toList()
          ..sort((a, b) => a.$2.compareTo(b.$2));
    final weak = topics.first;
    final strong = topics.last;
    return Row(
      children: [
        _topicTile(weak.$1, weak.$2, isWeak: weak.$2 < 60),
        const SizedBox(width: 8),
        _topicTile(strong.$1, strong.$2, isWeak: false),
      ],
    );
  }

  Widget _topicTile(String name, double accuracy, {required bool isWeak}) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isWeak
                ? _colors.pick(0xFFFFF1F2, 0xFF3B1820)
                : _colors.pick(0xFFF0FDF4, 0xFF12301F),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconLabel(
                isWeak ? tr('Weak topic') : tr('Strong topic'),
                icon: isWeak ? Icons.info_outline : Icons.check,
                style: TextStyle(
                  color: isWeak
                      ? _colors.error
                      : _colors.pick(0xFF15803D, 0xFF4ADE80),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _colors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                tr('{n}% quiz accuracy', {'n': accuracy.round()}),
                style: TextStyle(
                  color: isWeak
                      ? _colors.error
                      : _colors.pick(0xFF15803D, 0xFF4ADE80),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _courseCard(CourseModel course) {
    final attempts = _attempts
        .where((attempt) => attempt.courseId == course.courseId)
        .toList();
    final questions = attempts.fold<int>(
      0,
      (sum, attempt) => sum + attempt.questions.length,
    );
    final correct = attempts.fold<int>(
      0,
      (sum, attempt) => sum + attempt.correctCount,
    );
    final accuracy = questions == 0 ? null : correct / questions * 100;
    return SizedBox(
      width: (MediaQuery.sizeOf(context).width - 48) / 2,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: _card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bar_chart, color: _colors.primary, size: 16),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    course.courseCode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _colors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            NameText(
              course.courseName,
              maxLines: 2,
              style: TextStyle(
                color: _colors.text,
                fontSize: 13,
                height: 1.15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              accuracy == null
                  ? tr('No quiz data yet')
                  : tr('{n}% quiz accuracy', {'n': accuracy.round()}),
              style: TextStyle(color: _colors.secondaryText, fontSize: 10),
            ),
            const SizedBox(height: 5),
            LinearProgressIndicator(
              value: (accuracy ?? 0) / 100,
              color: _colors.primary,
              backgroundColor: _colors.track,
              minHeight: 4,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 5),
            Text(
              accuracy == null
                  ? tr('Topic completion unavailable')
                  : tr('{n} questions attempted', {'n': questions}),
              style: TextStyle(color: _colors.secondaryText, fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(String text) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card(),
    child: Text(
      text,
      style: TextStyle(color: _colors.secondaryText, fontSize: 11),
    ),
  );
  BoxDecoration _card() => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: _colors.border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .035),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );

  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: trSpacing(.8),
  );
  TextStyle get _title =>
      TextStyle(color: _colors.text, fontSize: 24, fontWeight: FontWeight.w700);
  TextStyle get _subtitle =>
      TextStyle(color: _colors.secondaryText, fontSize: 13);
  TextStyle get _section =>
      TextStyle(color: _colors.text, fontSize: 18, fontWeight: FontWeight.w700);
}

class _ReadinessRing extends StatelessWidget {
  const _ReadinessRing({required this.value});
  final double? value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 88,
    height: 88,
    child: Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: 86,
          height: 86,
          child: CircularProgressIndicator(
            value: value == null ? 0 : value! / 100,
            strokeWidth: 7,
            backgroundColor: AppPalette.of(context).divider,
            color: AppPalette.of(context).primary,
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value == null ? '—' : '${value!.round()}%',
              style: TextStyle(
                color: AppPalette.of(context).text,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              tr('READY'),
              style: TextStyle(
                color: AppPalette.of(context).secondaryText,
                fontSize: 8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

double? examReadiness(List<QuizAttemptModel> records) {
  final attempts = records
      .where((attempt) => attempt.questions.isNotEmpty)
      .toList();
  if (attempts.isEmpty) return null;
  final correct = attempts.fold<int>(
    0,
    (sum, attempt) => sum + attempt.correctCount,
  );
  final total = attempts.fold<int>(
    0,
    (sum, attempt) => sum + attempt.questions.length,
  );
  return total == 0 ? null : correct / total * 100;
}

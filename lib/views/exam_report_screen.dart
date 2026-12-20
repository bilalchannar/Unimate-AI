import 'package:flutter/material.dart';

import '../controllers/courses_controller.dart';
import '../controllers/quiz_controller.dart';
import '../models/course_model.dart';
import '../models/quiz_model.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class ExamReportScreen extends StatefulWidget {
  const ExamReportScreen({super.key});
  @override
  State<ExamReportScreen> createState() => _ExamReportScreenState();
}

class _ExamReportScreenState extends State<ExamReportScreen> {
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
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _brandHeader(),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      children: [
                        const Text('EXAM PREPARATION', style: _eyebrow),
                        const SizedBox(height: 4),
                        const Text('Exam Preparation Report', style: _title),
                        const SizedBox(height: 2),
                        const Text(
                          'Your readiness for the upcoming finals.',
                          style: _subtitle,
                        ),
                        const SizedBox(height: 15),
                        _readinessCard(readiness),
                        const SizedBox(height: 16),
                        const Text('Topic snapshot', style: _section),
                        const SizedBox(height: 8),
                        _topicSnapshot(),
                        const SizedBox(height: 17),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Course preparation',
                                style: _section,
                              ),
                            ),
                            Text(
                              '${_courses.length} courses',
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (_courses.isEmpty)
                          _empty(
                            'Add courses and complete quizzes to build your preparation report.',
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
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
    ),
    child: Row(
      children: [
        Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.school_outlined,
            color: Colors.white,
            size: 21,
          ),
        ),
        const SizedBox(width: 9),
        const Text(
          'UniMate',
          style: TextStyle(
            color: AppColors.primaryText,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Text(
          ' AI',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.calendar_month_outlined,
                color: AppColors.primary,
                size: 13,
              ),
              SizedBox(width: 5),
              Text(
                'Semester 04',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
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
                  const Text(
                    'Overall readiness',
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (readiness == null)
                    const Text(
                      'Insufficient quiz data',
                      style: TextStyle(
                        color: AppColors.secondaryText,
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
                            ? const Color(0xFFF0FDF4)
                            : const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        readiness >= 70 ? '● On track' : '● Needs attention',
                        style: TextStyle(
                          color: readiness >= 70
                              ? AppColors.success
                              : const Color(0xFFB45309),
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    readiness == null
                        ? 'Complete a quiz to calculate readiness.'
                        : 'Based on submitted quiz results.',
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(height: 1, color: Color(0xFFDCE4F0)),
        ),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Quiz accuracy',
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              readiness == null ? '—' : '${readiness.round()}%',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        LinearProgressIndicator(
          value: (readiness ?? 0) / 100,
          color: AppColors.primary,
          backgroundColor: const Color(0xFFEAF0F6),
          minHeight: 5,
          borderRadius: BorderRadius.circular(5),
        ),
        const SizedBox(height: 5),
        Text(
          '${_attempts.length} quiz attempts · syllabus completion data unavailable',
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 10),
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
      return _empty('Topic performance will appear after your first quiz.');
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
            color: isWeak ? const Color(0xFFFFF1F2) : const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isWeak ? 'ⓘ Weak topic' : '✓ Strong topic',
                style: TextStyle(
                  color: isWeak ? AppColors.error : const Color(0xFF15803D),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${accuracy.round()}% quiz accuracy',
                style: TextStyle(
                  color: isWeak ? AppColors.error : const Color(0xFF15803D),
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
                const Icon(Icons.bar_chart, color: AppColors.primary, size: 16),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    course.courseCode,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              course.courseName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 13,
                height: 1.15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              accuracy == null
                  ? 'No quiz data yet'
                  : 'Quiz accuracy  ${accuracy.round()}%',
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 10,
              ),
            ),
            const SizedBox(height: 5),
            LinearProgressIndicator(
              value: (accuracy ?? 0) / 100,
              color: AppColors.primary,
              backgroundColor: const Color(0xFFEAF0F6),
              minHeight: 4,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 5),
            Text(
              accuracy == null
                  ? 'Topic completion unavailable'
                  : '$questions questions attempted',
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 9,
              ),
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
      style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
    ),
  );
  BoxDecoration _card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: const Color(0xFFDCE4F0)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .035),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );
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
            backgroundColor: const Color(0xFFE2E8F0),
            color: AppColors.primary,
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value == null ? '—' : '${value!.round()}%',
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Text(
              'READY',
              style: TextStyle(
                color: AppColors.secondaryText,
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

const _eyebrow = TextStyle(
  color: AppColors.primary,
  fontSize: 10,
  fontWeight: FontWeight.w800,
  letterSpacing: .8,
);
const _title = TextStyle(
  color: AppColors.primaryText,
  fontSize: 24,
  fontWeight: FontWeight.w700,
);
const _subtitle = TextStyle(color: AppColors.secondaryText, fontSize: 13);
const _section = TextStyle(
  color: AppColors.primaryText,
  fontSize: 18,
  fontWeight: FontWeight.w700,
);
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

import '../l10n/tr.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/quiz_controller.dart';
import '../models/quiz_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/rich_content.dart';

class QuizResultsScreen extends StatefulWidget {
  const QuizResultsScreen({required this.attemptId, super.key});
  final String attemptId;
  @override
  State<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends State<QuizResultsScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _controller = QuizController();
  QuizAttemptModel? _attempt;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _attempt = await _controller.getAttempt(widget.attemptId);
    } catch (_) {
      if (mounted) {
        showNotice(
          context,
          'Could not load your quiz results. Check your connection and retry.',
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final attempt = _attempt;
    return Scaffold(
      backgroundColor: _colors.background,
      body: BrandedArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? Center(
                      child: CircularProgressIndicator(color: _colors.primary),
                    )
                  : attempt == null
                  ? Center(child: Text(tr('Quiz results could not be loaded.')))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                      children: [
                        Row(
                          children: [
                            IconButton(
                              tooltip: tr('Back'),
                              onPressed: () => context.go(AppRoutes.planner),
                              icon: const Icon(Icons.arrow_back),
                            ),
                            Text(
                              tr('QUIZ RESULTS'),
                              style: TextStyle(
                                color: _colors.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr('Your study insights'),
                          style: TextStyle(
                            color: _colors.text,
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          trJoin([attempt.courseName, attempt.title]),
                          style: TextStyle(
                            color: _colors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 13),
                        _summaryCard(attempt),
                        const SizedBox(height: 20),
                        Text(
                          tr('Topic performance'),
                          style: TextStyle(
                            color: _colors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('Correct answers by topic'),
                          style: TextStyle(
                            color: _colors.secondaryText,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 9),
                        _topicCard(attempt),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                tr('Learn from mistakes'),
                                style: TextStyle(
                                  color: _colors.text,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              tr('{n} to review', {
                                'n': attempt.incorrectCount,
                              }),
                              style: TextStyle(
                                color: _colors.secondaryText,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        _mistakes(attempt),
                        const SizedBox(height: 11),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.signatureGradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ElevatedButton(
                            onPressed: () => context.go(AppRoutes.weakTopics),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              minimumSize: const Size.fromHeight(48),
                            ),
                            child: Text(
                              tr('Review weak topics'),
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            const MainBottomNavigation(selectedIndex: 3),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(QuizAttemptModel attempt) => Container(
    padding: const EdgeInsets.all(15),
    decoration: _card(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          attempt.scorePercentage >= 70
              ? tr('Great work!')
              : tr('Keep practicing'),
          style: TextStyle(
            color: _colors.text,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          attempt.scorePercentage >= 70
              ? tr('You’re building strong foundations.')
              : tr('Review your missed questions and try again.'),
          style: TextStyle(color: _colors.secondaryText, fontSize: 11),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _ScoreRing(score: attempt.scorePercentage),
            const SizedBox(width: 22),
            Expanded(
              child: Column(
                children: [
                  _metric(
                    tr('Correct'),
                    attempt.correctCount,
                    _colors.pick(0xFF16A34A, 0xFF4ADE80),
                  ),
                  _metric(
                    tr('Incorrect'),
                    attempt.incorrectCount,
                    _colors.error,
                  ),
                  _metric(
                    tr('Unanswered'),
                    attempt.unansweredCount,
                    _colors.secondaryText,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _metric(String label, int value, Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Icon(Icons.circle, color: color, size: 8),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(color: _colors.secondaryText, fontSize: 11),
          ),
        ),
        Text(
          '$value',
          style: TextStyle(
            color: _colors.text,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );

  Widget _topicCard(QuizAttemptModel attempt) {
    final topicCounts = <String, List<int>>{};
    for (var i = 0; i < attempt.questions.length; i++) {
      final question = attempt.questions[i];
      final entry = topicCounts.putIfAbsent(
        question.topic.isEmpty ? 'General' : question.topic,
        () => [0, 0],
      );
      entry[1]++;
      if (i < attempt.answers.length &&
          attempt.answers[i] == question.correctAnswer) {
        entry[0]++;
      }
    }
    if (topicCounts.isEmpty) {
      return _empty(tr('No topic data was included with this quiz.'));
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _card(),
      child: Column(
        children: topicCounts.entries.map((entry) {
          final correct = entry.value[0];
          final total = entry.value[1];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: RichContent(
                        entry.key,
                        style: TextStyle(fontSize: 11, color: _colors.text),
                      ),
                    ),
                    Text(
                      '$correct/$total',
                      style: TextStyle(
                        color: _colors.secondaryText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: correct / total,
                    minHeight: 5,
                    backgroundColor: _colors.track,
                    color: _colors.primary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _mistakes(QuizAttemptModel attempt) {
    final misses = <int>[];
    for (var i = 0; i < attempt.questions.length; i++) {
      if (i < attempt.answers.length &&
          attempt.answers[i] != null &&
          attempt.answers[i] != attempt.questions[i].correctAnswer) {
        misses.add(i);
      }
    }
    if (misses.isEmpty) {
      return _empty(tr('No incorrect answers in this attempt.'));
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _card(),
      child: Column(
        children: misses.map((index) {
          final question = attempt.questions[index];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline, color: _colors.error, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichContent(
                        question.questionText,
                        style: TextStyle(
                          color: _colors.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      RichContent(
                        tr('Your answer: {answer}', {
                          'answer': question.options[attempt.answers[index]!],
                        }),
                        style: TextStyle(color: _colors.error, fontSize: 11),
                      ),
                      RichContent(
                        tr('Correct answer: {answer}', {
                          'answer': question.options[question.correctAnswer],
                        }),
                        style: TextStyle(color: _colors.success, fontSize: 11),
                      ),
                      if (question.explanation.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        RichContent(
                          question.explanation,
                          style: TextStyle(
                            color: _colors.secondaryText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _empty(String message) => Container(
    padding: const EdgeInsets.all(18),
    alignment: Alignment.center,
    decoration: _card(),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: TextStyle(color: _colors.secondaryText, fontSize: 12),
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
}

class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.score});
  final double score;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 102,
    height: 102,
    child: CustomPaint(
      painter: _RingPainter(score, AppPalette.of(context).divider),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${score.round()}%',
            style: TextStyle(
              color: AppPalette.of(context).text,
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            tr('SCORE'),
            style: TextStyle(
              color: AppPalette.of(context).secondaryText,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.score, this.track);
  final double score;
  final Color track;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8;
    final progress = Paint()
      ..shader = const SweepGradient(
        colors: [AppColors.secondary, AppColors.primary, AppColors.accent],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, base);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * (score / 100).clamp(0, 1),
      false,
      progress,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.score != score || oldDelegate.track != track;
}

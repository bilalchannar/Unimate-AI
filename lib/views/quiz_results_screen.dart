import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/quiz_controller.dart';
import '../models/quiz_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class QuizResultsScreen extends StatefulWidget {
  const QuizResultsScreen({required this.attemptId, super.key});
  final String attemptId;
  @override
  State<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends State<QuizResultsScreen> {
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
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final attempt = _attempt;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    )
                  : attempt == null
                  ? const Center(
                      child: Text('Quiz results could not be loaded.'),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => context.go(AppRoutes.planner),
                              icon: const Icon(Icons.arrow_back),
                            ),
                            const Text(
                              'QUIZ RESULTS',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Your study insights',
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${attempt.courseName}  ·  ${attempt.title}',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 13),
                        _summaryCard(attempt),
                        const SizedBox(height: 20),
                        const Text(
                          'Topic performance',
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Correct answers by topic',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 9),
                        _topicCard(attempt),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Learn from mistakes',
                                style: TextStyle(
                                  color: AppColors.primaryText,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              '${attempt.incorrectCount} to review',
                              style: const TextStyle(
                                color: AppColors.secondaryText,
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
                            child: const Text(
                              'Review weak topics',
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
          attempt.scorePercentage >= 70 ? 'Great work!' : 'Keep practicing',
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          attempt.scorePercentage >= 70
              ? 'You’re building strong foundations.'
              : 'Review your missed questions and try again.',
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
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
                    'Correct',
                    attempt.correctCount,
                    const Color(0xFF16A34A),
                  ),
                  _metric('Incorrect', attempt.incorrectCount, AppColors.error),
                  _metric(
                    'Unanswered',
                    attempt.unansweredCount,
                    AppColors.secondaryText,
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
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 11,
            ),
          ),
        ),
        Text(
          '$value',
          style: const TextStyle(
            color: AppColors.primaryText,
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
      return _empty('No topic data was included with this quiz.');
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
                      child: Text(
                        entry.key,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ),
                    Text(
                      '$correct/$total',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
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
                    backgroundColor: const Color(0xFFEAF0F6),
                    color: AppColors.primary,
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
    if (misses.isEmpty) return _empty('No incorrect answers in this attempt.');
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
                const Icon(
                  Icons.error_outline,
                  color: AppColors.error,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        question.topic.isEmpty
                            ? question.questionText
                            : question.topic,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        question.explanation.isEmpty
                            ? 'Correct answer: ${question.options[question.correctAnswer]}'
                            : question.explanation,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 10,
                        ),
                      ),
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
      style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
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

class _ScoreRing extends StatelessWidget {
  const _ScoreRing({required this.score});
  final double score;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 102,
    height: 102,
    child: CustomPaint(
      painter: _RingPainter(score),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${score.round()}%',
            style: const TextStyle(
              color: AppColors.primaryText,
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Text(
            'SCORE',
            style: TextStyle(
              color: AppColors.secondaryText,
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
  _RingPainter(this.score);
  final double score;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final base = Paint()
      ..color = const Color(0xFFE2E8F0)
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
      oldDelegate.score != score;
}

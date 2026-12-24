import '../l10n/tr.dart';
import '../widgets/icon_label.dart';
import '../widgets/semester_label.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/quiz_controller.dart';
import '../models/quiz_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/rich_content.dart';

class TopicAccuracy {
  const TopicAccuracy(this.topic, this.course, this.accuracy, this.quizId);
  final String topic;
  final String course;
  final double accuracy;
  final String quizId;
}

class WeakTopicsScreen extends StatefulWidget {
  const WeakTopicsScreen({super.key});
  @override
  State<WeakTopicsScreen> createState() => _WeakTopicsScreenState();
}

class _WeakTopicsScreenState extends State<WeakTopicsScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _controller = QuizController();
  List<QuizAttemptModel> _attempts = [];
  bool _loading = true;
  bool _lowestFirst = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _controller.loadAttempts();
    _attempts = _controller.attempts;
    if (mounted) setState(() => _loading = false);
  }

  List<TopicAccuracy> get _topics {
    final lowestFirst = topicAccuracy(_attempts);
    return _lowestFirst ? lowestFirst : lowestFirst.reversed.toList();
  }

  @override
  Widget build(BuildContext context) {
    final topics = _topics;
    final weak = topics.where((topic) => topic.accuracy < 60).length;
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
                        Text(tr('LEARNING INSIGHTS'), style: _eyebrow),
                        const SizedBox(height: 4),
                        Text(tr('Weak Topics'), style: _title),
                        const SizedBox(height: 2),
                        Text(
                          tr('See what to revise from your quiz results.'),
                          style: _subtitle,
                        ),
                        const SizedBox(height: 14),
                        if (_controller.errorMessage != null)
                          _empty(tr(_controller.errorMessage!))
                        else if (topics.isEmpty) ...[
                          _summary(0),
                          const SizedBox(height: 14),
                          _empty(
                            tr(
                              'Your topic insights will appear here after you complete a quiz.',
                            ),
                          ),
                        ] else ...[
                          _summary(weak),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tr('Topic accuracy'),
                                  style: TextStyle(
                                    color: _colors.text,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => setState(
                                  () => _lowestFirst = !_lowestFirst,
                                ),
                                icon: const Icon(Icons.sort, size: 14),
                                label: Text(
                                  _lowestFirst
                                      ? tr('Lowest first')
                                      : tr('Highest first'),
                                  style: const TextStyle(fontSize: 10),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: _colors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                          ...topics.asMap().entries.map(
                            (entry) => _topicCard(entry.key, entry.value),
                          ),
                          const SizedBox(height: 10),
                          _legend(),
                        ],
                      ],
                    ),
            ),
            const MainBottomNavigation(selectedIndex: 1),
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
        _semesterChip(),
      ],
    ),
  );
  Widget _semesterChip() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: _colors.tint,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        Icon(Icons.calendar_month_outlined, color: _colors.primary, size: 13),
        SizedBox(width: 5),
        SemesterLabel(),
      ],
    ),
  );
  Widget _summary(int count) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: _colors.tint,
      border: Border.all(color: _colors.tintBorder),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _colors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.track_changes_outlined, color: _colors.primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trCount(
                  count,
                  '{n} topic needs attention',
                  '{n} topics need attention',
                ),
                style: TextStyle(
                  color: _colors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                tr('Start with topics below 60% accuracy.'),
                style: TextStyle(color: _colors.secondaryText, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _topicCard(int index, TopicAccuracy topic) {
    final color = topic.accuracy < 60
        ? _colors.error
        : topic.accuracy < 80
        ? const Color(0xFFEA8A00)
        : _colors.success;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: _card(),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _colors.muted,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${index + 1}'.padLeft(2, '0'),
                style: TextStyle(
                  color: _colors.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichContent(
                    topic.topic,
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    topic.course,
                    style: TextStyle(
                      color: _colors.secondaryText,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 136,
                    child: LinearProgressIndicator(
                      value: (topic.accuracy / 100).clamp(0, 1),
                      color: color,
                      backgroundColor: _colors.track,
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: IconLabel.dot(
                    '${topic.accuracy.round()}%',
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                OutlinedButton(
                  onPressed: () => context.push(
                    '${AppRoutes.quiz}?id=${Uri.encodeComponent(topic.quizId)}',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(58, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    foregroundColor: _colors.primary,
                    side: BorderSide(
                      color: _colors.pick(0xFFCBD5FF, 0xFF3A4680),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: IconLabel(
                    tr('Revise'),
                    icon: Icons.arrow_forward,
                    iconAfter: true,
                    style: TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legend() => Container(
    padding: const EdgeInsets.symmetric(vertical: 9),
    decoration: BoxDecoration(
      color: _colors.muted,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconLabel.dot(
          tr('<60% Focus'),
          iconColor: _colors.error,
          style: const TextStyle(fontSize: 10),
        ),
        IconLabel.dot(
          tr('60–79% Review'),
          iconColor: const Color(0xFFEA8A00),
          style: const TextStyle(fontSize: 10),
        ),
        IconLabel.dot(
          tr('80%+ Strong'),
          iconColor: _colors.success,
          style: const TextStyle(fontSize: 10),
        ),
      ],
    ),
  );
  Widget _empty(String text) => Container(
    padding: const EdgeInsets.all(22),
    decoration: _card(),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: _colors.secondaryText, fontSize: 12),
    ),
  );
  BoxDecoration _card() => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.circular(15),
    border: Border.all(color: _colors.border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .03),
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
      TextStyle(color: _colors.text, fontSize: 27, fontWeight: FontWeight.w700);
  TextStyle get _subtitle =>
      TextStyle(color: _colors.secondaryText, fontSize: 13);
}

List<TopicAccuracy> topicAccuracy(List<QuizAttemptModel> records) {
  final stats = <String, List<int>>{};
  final labels = <String, (String, String)>{};
  for (final attempt in records) {
    for (var i = 0; i < attempt.questions.length; i++) {
      final question = attempt.questions[i];
      final name = question.topic.trim().isEmpty
          ? 'General'
          : question.topic.trim();
      final key = '${attempt.courseId}::$name';
      final count = stats.putIfAbsent(key, () => [0, 0]);
      count[1]++;
      if (i < attempt.answers.length &&
          attempt.answers[i] == question.correctAnswer) {
        count[0]++;
      }
      labels[key] = (attempt.courseName, attempt.quizId);
    }
  }
  final result = stats.entries
      .map(
        (entry) => TopicAccuracy(
          entry.key.split('::').last,
          labels[entry.key]!.$1,
          entry.value[1] == 0 ? 0 : entry.value[0] / entry.value[1] * 100,
          labels[entry.key]!.$2,
        ),
      )
      .toList();
  result.sort((a, b) => a.accuracy.compareTo(b.accuracy));
  return result;
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/quiz_controller.dart';
import '../models/quiz_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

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
  final _controller = QuizController();
  List<QuizAttemptModel> _attempts = [];
  bool _loading = true;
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

  List<TopicAccuracy> get _topics => topicAccuracy(_attempts);
  @override
  Widget build(BuildContext context) {
    final topics = _topics;
    final weak = topics.where((topic) => topic.accuracy < 60).length;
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
                        const Text('LEARNING INSIGHTS', style: _eyebrow),
                        const SizedBox(height: 4),
                        const Text('Weak Topics', style: _title),
                        const SizedBox(height: 2),
                        const Text(
                          'See what to revise from your quiz results.',
                          style: _subtitle,
                        ),
                        const SizedBox(height: 14),
                        if (_controller.errorMessage != null)
                          _empty(_controller.errorMessage!)
                        else if (topics.isEmpty) ...[
                          _summary(0),
                          const SizedBox(height: 14),
                          _empty(
                            'Your topic insights will appear here after you complete a quiz.',
                          ),
                        ] else ...[
                          _summary(weak),
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Topic accuracy',
                                  style: TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => setState(
                                  () => topics.sort(
                                    (a, b) => a.accuracy.compareTo(b.accuracy),
                                  ),
                                ),
                                icon: const Icon(Icons.sort, size: 14),
                                label: const Text(
                                  'Lowest first',
                                  style: TextStyle(fontSize: 10),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.secondaryText,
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
        _semesterChip(),
      ],
    ),
  );
  Widget _semesterChip() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFEEF2FF),
      borderRadius: BorderRadius.circular(18),
    ),
    child: const Row(
      children: [
        Icon(Icons.calendar_month_outlined, color: AppColors.primary, size: 13),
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
  );
  Widget _summary(int count) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFEEF2FF),
      border: Border.all(color: const Color(0xFFDDE3FF)),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.track_changes_outlined,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count ${count == 1 ? 'topic needs' : 'topics need'} attention',
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Text(
                'Start with topics below 60% accuracy.',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _topicCard(int index, TopicAccuracy topic) {
    final color = topic.accuracy < 60
        ? AppColors.error
        : topic.accuracy < 80
        ? const Color(0xFFEA8A00)
        : AppColors.success;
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
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${index + 1}'.padLeft(2, '0'),
                style: const TextStyle(
                  color: AppColors.secondaryText,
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
                  Text(
                    topic.topic,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    topic.course,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 136,
                    child: LinearProgressIndicator(
                      value: (topic.accuracy / 100).clamp(0, 1),
                      color: color,
                      backgroundColor: const Color(0xFFE8EEF5),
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
                  child: Text(
                    '● ${topic.accuracy.round()}%',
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
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: Color(0xFFCBD5FF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: const Text('Revise →', style: TextStyle(fontSize: 10)),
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
      color: const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Text('🔴 <60% Focus', style: TextStyle(fontSize: 10)),
        Text('🟠 60–79% Review', style: TextStyle(fontSize: 10)),
        Text('🟢 80%+ Strong', style: TextStyle(fontSize: 10)),
      ],
    ),
  );
  Widget _empty(String text) => Container(
    padding: const EdgeInsets.all(22),
    decoration: _card(),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
    ),
  );
  BoxDecoration _card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(15),
    border: Border.all(color: const Color(0xFFDCE4F0)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .03),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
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
  fontSize: 27,
  fontWeight: FontWeight.w700,
);
const _subtitle = TextStyle(color: AppColors.secondaryText, fontSize: 13);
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

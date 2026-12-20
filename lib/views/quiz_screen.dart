import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/quiz_controller.dart';
import '../models/quiz_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({this.quizId = '', super.key});
  final String quizId;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  final _controller = QuizController();
  QuizModel? _quiz;
  List<QuizModel> _quizzes = [];
  List<int?> _answers = [];
  int _index = 0;
  int _secondsRemaining = 0;
  int _durationAtStart = 0;
  DateTime? _startedAt;
  Timer? _timer;
  bool _submitting = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    if (widget.quizId.isEmpty) {
      await _controller.loadQuizzes();
      _quizzes = _controller.quizzes;
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      _quiz = await _controller.getQuiz(widget.quizId);
      if (!mounted) return;
      if (_quiz != null && _quiz!.questions.isNotEmpty) {
        _answers = List<int?>.filled(_quiz!.questions.length, null);
        _secondsRemaining = _quiz!.durationMinutes * 60;
        _durationAtStart = _secondsRemaining;
        _startedAt = DateTime.now();
        _startTimer();
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _submitting) return;
      final left = quizSecondsLeft(
        _durationAtStart,
        _startedAt!,
        DateTime.now(),
      );
      if (left == 0) {
        setState(() => _secondsRemaining = 0);
        timer.cancel();
        _submit(auto: true);
      } else {
        setState(() => _secondsRemaining = left);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _startedAt != null &&
        _quiz != null &&
        !_submitting) {
      final remaining = quizSecondsLeft(
        _durationAtStart,
        _startedAt!,
        DateTime.now(),
      );
      setState(() => _secondsRemaining = remaining);
      if (remaining == 0) _submit(auto: true);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }
    final quiz = _quiz;
    if (quiz == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => context.go(AppRoutes.planner),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        const Text('PRACTICE QUIZ', style: _eyebrow),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text('Practice quizzes', style: _title),
                    const SizedBox(height: 8),
                    if (_controller.errorMessage != null)
                      Text(
                        _controller.errorMessage!,
                        style: const TextStyle(color: AppColors.error),
                      )
                    else if (_quizzes.isEmpty)
                      const Text(
                        'No quizzes are available yet. Quiz questions must be added to your student account before you can begin a real practice quiz.',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          height: 1.5,
                        ),
                      )
                    else
                      ..._quizzes.map(
                        (item) => Card(
                          color: Colors.white,
                          child: ListTile(
                            title: Text(item.title),
                            subtitle: Text(
                              '${item.courseName} · ${item.questions.length} questions',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push(
                              '${AppRoutes.quiz}?id=${Uri.encodeComponent(item.quizId)}',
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
    if (quiz.questions.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                '“${quiz.title}” has no questions yet.',
                style: const TextStyle(color: AppColors.secondaryText),
              ),
            ),
          ),
        ),
      );
    }
    final question = quiz.questions[_index];
    final done = _answers.where((answer) => answer != null).length;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.go(AppRoutes.planner),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const Expanded(child: Text('PRACTICE QUIZ', style: _eyebrow)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: Color(0xFFEA580C),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _formatDuration(_secondsRemaining),
                          style: const TextStyle(
                            color: Color(0xFFEA580C),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Question ${_index + 1} of ${quiz.questions.length}',
                          style: const TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '${((done / quiz.questions.length) * 100).round()}% complete',
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (_index + 1) / quiz.questions.length,
                    color: AppColors.primary,
                    backgroundColor: const Color(0xFFE2E8F0),
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 21),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${quiz.courseName.toUpperCase()} · ${question.topic.toUpperCase()}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 13),
                        Text(
                          question.questionText,
                          style: const TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 18,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Select one answer',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...question.options.asMap().entries.map(
                          (entry) => _option(
                            entry.key,
                            entry.value,
                            _answers[_index] == entry.key,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 19),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Question navigator',
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '$done answered',
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: List.generate(quiz.questions.length, (index) {
                      final current = _index == index;
                      final answered = _answers[index] != null;
                      return InkWell(
                        onTap: () => setState(() => _index = index),
                        child: Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: current
                                ? AppColors.primary
                                : answered
                                ? const Color(0xFFEEF2FF)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: current
                                  ? AppColors.primary
                                  : const Color(0xFFDCE4F0),
                            ),
                          ),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: current
                                  ? Colors.white
                                  : AppColors.primaryText,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  const Wrap(
                    spacing: 14,
                    children: [
                      _Legend(
                        color: AppColors.secondaryText,
                        label: 'Answered',
                      ),
                      _Legend(color: AppColors.primary, label: 'Current'),
                      _Legend(color: Color(0xFF94A3B8), label: 'Not answered'),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _index > 0
                              ? () => setState(() => _index--)
                              : null,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(45),
                            foregroundColor: AppColors.primaryText,
                            side: const BorderSide(color: Color(0xFFDCE4F0)),
                            backgroundColor: Colors.white,
                          ),
                          child: const Text('Previous'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _index < quiz.questions.length - 1
                              ? () => setState(() => _index++)
                              : null,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(45),
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Next question'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _submitting ? null : () => _confirmSubmit(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      foregroundColor: AppColors.primary,
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFDCE4F0)),
                    ),
                    child: const Text('Submit quiz'),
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

  Widget _option(int index, String label, bool selected) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: InkWell(
      onTap: () {
        if (!_submitting && _secondsRemaining > 0) {
          setState(() => _answers[_index] = index);
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEEF2FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFDCE4F0),
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: selected
                  ? AppColors.primary
                  : const Color(0xFFF1F5F9),
              child: Text(
                String.fromCharCode(65 + index),
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.secondaryText,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.primary : AppColors.primaryText,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check, color: AppColors.primary, size: 18),
          ],
        ),
      ),
    ),
  );

  Future<void> _confirmSubmit() async {
    final unanswered = _answers.where((answer) => answer == null).length;
    final okay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Submit quiz?'),
        content: Text(
          unanswered == 0
              ? 'Submit your answers now?'
              : 'You have $unanswered unanswered questions. Submit anyway?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continue quiz'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (mounted && okay == true) _submit();
  }

  Future<void> _submit({bool auto = false}) async {
    if (_submitting || _quiz == null) return;
    _submitting = true;
    _timer?.cancel();
    final attempt = QuizAttemptModel.fromAnswers(
      quizId: _quiz!.quizId,
      title: _quiz!.title,
      courseId: _quiz!.courseId,
      courseName: _quiz!.courseName,
      questions: _quiz!.questions,
      answers: _answers,
      startedAt: _startedAt ?? DateTime.now(),
      submittedAt: DateTime.now(),
    );
    final id = await _controller.submit(attempt);
    if (!mounted) return;
    if (id == null) {
      _submitting = false;
      if (_secondsRemaining > 0) _startTimer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            auto
                ? 'Time ended, but your quiz could not be saved.'
                : 'Your quiz could not be submitted. Please try again.',
          ),
        ),
      );
      return;
    }
    context.go('${AppRoutes.quizResults}?id=${Uri.encodeComponent(id)}');
  }

  String _formatDuration(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(17),
    border: Border.all(color: const Color(0xFFDCE4F0)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .035),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 8, color: color),
      const SizedBox(width: 4),
      Text(
        label,
        style: const TextStyle(color: AppColors.secondaryText, fontSize: 10),
      ),
    ],
  );
}

const _eyebrow = TextStyle(
  color: AppColors.primary,
  fontSize: 10,
  fontWeight: FontWeight.w800,
  letterSpacing: .3,
);
const _title = TextStyle(
  color: AppColors.primaryText,
  fontSize: 25,
  fontWeight: FontWeight.w700,
);
int quizSecondsLeft(int duration, DateTime start, DateTime now) =>
    (duration - now.difference(start).inSeconds).clamp(0, duration);

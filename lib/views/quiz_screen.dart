import '../l10n/tr.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../controllers/quiz_controller.dart';
import '../models/quiz_model.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/rich_content.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({this.quizId = '', super.key});
  final String quizId;

  /// True while a started quiz holds answers that are not submitted yet.
  static bool _hasUnsavedAnswers = false;

  /// Asks before the student loses the answers of a running quiz.
  static Future<bool> confirmLeave(BuildContext context) async {
    if (!_hasUnsavedAnswers ||
        Supabase.instance.client.auth.currentUser == null) {
      return true;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Leave quiz?')),
        content: Text(
          tr(
            'Your answers are not submitted yet. They will be lost if you leave.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Continue quiz')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Leave')),
          ),
        ],
      ),
    );
    if (leave == true) _hasUnsavedAnswers = false;
    return leave == true;
  }

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  AppPalette get _colors => AppPalette.of(context);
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
      if (mounted && _controller.errorMessage != null) {
        showNotice(context, _controller.errorMessage!);
      }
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
    } catch (_) {
      if (mounted) {
        showNotice(
          context,
          'Could not load your quiz. Check your connection and retry.',
        );
      }
    }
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
    if (_answers.isNotEmpty) QuizScreen._hasUnsavedAnswers = false;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: _colors.background,
        body: Center(child: CircularProgressIndicator(color: _colors.primary)),
      );
    }
    final quiz = _quiz;
    if (quiz == null) {
      return Scaffold(
        backgroundColor: _colors.background,
        body: BrandedArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: tr('Back'),
                          onPressed: () => context.go(AppRoutes.planner),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        Text(tr('PRACTICE QUIZ'), style: _eyebrow),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(tr('Practice quizzes'), style: _title),
                    const SizedBox(height: 8),
                    if (_controller.errorMessage != null)
                      Text(
                        tr(_controller.errorMessage!),
                        style: TextStyle(color: _colors.error),
                      )
                    else if (_quizzes.isEmpty)
                      Text(
                        tr(
                          'No quizzes yet. Create one from your own material in AI Tutor.',
                        ),
                        style: TextStyle(
                          color: _colors.secondaryText,
                          height: 1.5,
                        ),
                      )
                    else
                      ..._quizzes.map(
                        (item) => Card(
                          color: _colors.surface,
                          child: ListTile(
                            title: Text(item.title),
                            subtitle: Text(
                              trJoin([
                                item.courseName,
                                tr('{n} questions', {
                                  'n': item.questions.length,
                                }),
                              ]),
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
        backgroundColor: _colors.background,
        body: BrandedArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                tr('“{title}” has no questions yet.', {'title': quiz.title}),
                style: TextStyle(color: _colors.secondaryText),
              ),
            ),
          ),
        ),
      );
    }
    final question = quiz.questions[_index];
    final done = _answers.where((answer) => answer != null).length;
    return Scaffold(
      backgroundColor: _colors.background,
      body: BrandedArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: tr('Back'),
                    onPressed: () => context.go(AppRoutes.planner),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(child: Text(tr('PRACTICE QUIZ'), style: _eyebrow)),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _colors.pick(0xFFFFF7ED, 0xFF33260F),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 16,
                          color: _colors.pick(0xFFEA580C, 0xFFFB923C),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _formatDuration(_secondsRemaining),
                          style: TextStyle(
                            color: _colors.pick(0xFFEA580C, 0xFFFB923C),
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
                          tr('Question {n} of {total}', {
                            'n': _index + 1,
                            'total': quiz.questions.length,
                          }),
                          style: TextStyle(
                            color: _colors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        tr('{n}% complete', {
                          'n': ((done / quiz.questions.length) * 100).round(),
                        }),
                        style: TextStyle(
                          color: _colors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (_index + 1) / quiz.questions.length,
                    color: _colors.primary,
                    backgroundColor: _colors.divider,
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
                        RichContent(
                          '${quiz.courseName.toUpperCase()} · ${question.topic.contains(r'\') ? question.topic : question.topic.toUpperCase()}',
                          style: TextStyle(
                            color: _colors.primary,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 13),
                        RichContent(
                          question.questionText,
                          style: TextStyle(
                            color: _colors.text,
                            fontSize: 18,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          tr('Select one answer'),
                          style: TextStyle(
                            color: _colors.secondaryText,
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
                      Expanded(
                        child: Text(
                          tr('Question navigator'),
                          style: TextStyle(
                            color: _colors.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        tr('{n} answered', {'n': done}),
                        style: TextStyle(
                          color: _colors.secondaryText,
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
                                ? _colors.tint
                                : _colors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: current ? _colors.primary : _colors.border,
                            ),
                          ),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: current ? Colors.white : _colors.text,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 14,
                    children: [
                      _Legend(
                        color: _colors.secondaryText,
                        label: tr('Answered'),
                      ),
                      _Legend(color: _colors.primary, label: tr('Current')),
                      _Legend(color: _colors.hint, label: tr('Not answered')),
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
                            foregroundColor: _colors.text,
                            side: BorderSide(color: _colors.border),
                            backgroundColor: _colors.surface,
                          ),
                          child: Text(tr('Previous')),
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
                          child: Text(tr('Next question')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _submitting ? null : () => _confirmSubmit(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      foregroundColor: _colors.primary,
                      backgroundColor: _colors.surface,
                      side: BorderSide(color: _colors.border),
                    ),
                    child: Text(tr('Submit quiz')),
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
          QuizScreen._hasUnsavedAnswers = true;
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _colors.tint : _colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? _colors.primary : _colors.border,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: selected ? AppColors.primary : _colors.muted,
              child: Text(
                String.fromCharCode(65 + index),
                style: TextStyle(
                  color: selected ? Colors.white : _colors.secondaryText,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: RichContent(
                label,
                style: TextStyle(
                  color: selected ? _colors.primary : _colors.text,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (selected) Icon(Icons.check, color: _colors.primary, size: 18),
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
        backgroundColor: _colors.surface,
        title: Text(tr('Submit quiz?')),
        content: Text(
          unanswered == 0
              ? tr('Submit your answers now?')
              : trCount(
                  unanswered,
                  'You have {n} unanswered question. Submit anyway?',
                  'You have {n} unanswered questions. Submit anyway?',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Continue quiz')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Submit')),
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
      showNotice(
        context,
        auto
            ? 'Time ended, but your quiz could not be saved.'
            : 'Your quiz could not be submitted. Please try again.',
      );
      return;
    }
    QuizScreen._hasUnsavedAnswers = false;
    showNotice(context, 'Quiz submitted.', success: true);
    context.go('${AppRoutes.quizResults}?id=${Uri.encodeComponent(id)}');
  }

  String _formatDuration(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  BoxDecoration _cardDecoration() => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.circular(17),
    border: Border.all(color: _colors.border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .035),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ],
  );

  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: trSpacing(.3),
  );
  TextStyle get _title =>
      TextStyle(color: _colors.text, fontSize: 25, fontWeight: FontWeight.w700);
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
        style: TextStyle(
          color: AppPalette.of(context).secondaryText,
          fontSize: 10,
        ),
      ),
    ],
  );
}

int quizSecondsLeft(int duration, DateTime start, DateTime now) =>
    (duration - now.difference(start).inSeconds).clamp(0, duration);

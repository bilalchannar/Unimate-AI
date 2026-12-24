import '../l10n/tr.dart';
import '../widgets/semester_label.dart';
import '../widgets/app_notice.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/material.dart';

import '../controllers/study_plan_controller.dart';
import '../models/study_plan_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/name_text.dart';

class AiStudyPlanScreen extends StatefulWidget {
  const AiStudyPlanScreen({super.key});

  @override
  State<AiStudyPlanScreen> createState() => _AiStudyPlanScreenState();
}

class _AiStudyPlanScreenState extends State<AiStudyPlanScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _controller = StudyPlanController();
  final _hours = TextEditingController(text: '6');
  StudyPlanModel? _plan;
  DateTime _selectedDay = DateTime.now();
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _hours.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _controller.load();
    _plan = _controller.plan;
    if (_plan != null) {
      _hours.text = _plan!.availableHoursPerWeek.toString();
      _selectedDay = _plan!.blocks.firstOrNull?.date ?? _plan!.weekStartDate;
    }
    if (mounted) {
      setState(() {
        _loading = false;
        _error = _controller.errorMessage;
      });
    }
  }

  DateTime get _monday {
    final date = _plan?.weekStartDate ?? DateTime.now();
    return DateTime(date.year, date.month, date.day);
  }

  List<StudyBlockModel> get _dayBlocks =>
      (_plan?.blocks ?? [])
          .where((block) => DateUtils.isSameDay(block.date, _selectedDay))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  @override
  Widget build(BuildContext context) {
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
                        Text(tr('PERSONALIZED PLANNING'), style: _eyebrow),
                        const SizedBox(height: 4),
                        Text(tr('AI Study Plan'), style: _title),
                        const SizedBox(height: 2),
                        Text(
                          tr('A weekly schedule built around your classes.'),
                          style: _subtitle,
                        ),
                        const SizedBox(height: 13),
                        if (_plan == null)
                          _empty(
                            tr(
                              'Generate a study plan from your saved courses, upcoming tasks, and quiz results.',
                            ),
                          )
                        else
                          _summaryCard(_plan!),
                        const SizedBox(height: 13),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                tr('Available hours per week'),
                                style: TextStyle(
                                  color: _colors.text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 94,
                              child: TextField(
                                controller: _hours,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                decoration: InputDecoration(
                                  isDense: true,
                                  suffixText: tr('hrs'),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 42,
                          child: ElevatedButton.icon(
                            onPressed: _loading ? null : _generate,
                            icon: const Icon(Icons.autorenew, size: 17),
                            label: Text(
                              _plan == null ? tr('Generate') : tr('Regenerate'),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          ),
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 7),
                            child: Text(
                              tr(_error!),
                              style: TextStyle(
                                color: _colors.error,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        if (_plan != null) ...[
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tr('Weekly timetable'),
                                  style: TextStyle(
                                    color: _colors.text,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                trDateRange(
                                  _monday,
                                  _monday.add(const Duration(days: 6)),
                                ),
                                style: TextStyle(
                                  color: _colors.secondaryText,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _weekSelector(),
                          const SizedBox(height: 8),
                          if (_dayBlocks.isEmpty)
                            _empty(
                              tr('No study blocks planned for {day}.', {
                                'day': trDate('EEEE', _selectedDay),
                              }),
                            )
                          else
                            ..._dayBlocks.map(_blockCard),
                          const SizedBox(height: 10),
                          Text(
                            tr(
                              'Gemini uses your courses, deadlines and quiz results for new plans. Scheduled classes are excluded.',
                            ),
                            style: TextStyle(
                              color: _colors.secondaryText,
                              fontSize: 10,
                              height: 1.4,
                            ),
                          ),
                        ],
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

  Widget _summaryCard(StudyPlanModel plan) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: AppColors.signatureGradient,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: AppColors.primary.withValues(alpha: .12),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('UNIMATE STUDY PLAN'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: trSpacing(.8),
                ),
              ),
              const SizedBox(height: 5),
              Text(
                trJoin([
                  trCount(plan.blocks.length, '{n} block', '{n} blocks'),
                  trCount(
                    (plan.totalStudyMinutes / 60).round(),
                    '1 hour',
                    '{n} hours',
                  ),
                ]),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                plan.priorities.join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ],
          ),
        ),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white54),
          ),
          child: const Icon(Icons.auto_awesome, color: Colors.white, size: 25),
        ),
      ],
    ),
  );

  Widget _weekSelector() {
    final monday = _monday;
    return Row(
      children: List.generate(7, (index) {
        final date = monday.add(Duration(days: index));
        final selected = DateUtils.isSameDay(date, _selectedDay);
        return Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: InkWell(
              onTap: () => setState(() => _selectedDay = date),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : _colors.tint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      trDate('E', date)[0],
                      style: TextStyle(
                        color: selected ? Colors.white : _colors.secondaryText,
                        fontSize: 9,
                      ),
                    ),
                    Text(
                      trDate('d', date),
                      style: TextStyle(
                        color: selected ? Colors.white : _colors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _blockCard(StudyBlockModel block) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: InkWell(
      onTap: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: _colors.surface,
          title: Text(block.topic),
          content: Text(
            [
              '${block.courseName} (${block.courseCode})',
              trJoin([trDate('EEEE, MMM d', block.date), trTime(block.date)]),
              trJoin([
                tr('{n} minutes', {'n': block.durationMinutes}),
                tr('{level} priority', {'level': tr(block.priority)}),
              ]),
            ].join('\n'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('Close')),
            ),
          ],
        ),
      ),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: _colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _colors.border),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trDate('EEE', block.date),
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    trTime(block.date),
                    style: TextStyle(color: _colors.secondaryText, fontSize: 9),
                  ),
                ],
              ),
            ),
            Container(
              width: 3,
              height: 28,
              decoration: BoxDecoration(
                color: block.priority == 'High'
                    ? _colors.primary
                    : AppColors.accent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NameText(
                    block.topic,
                    style: TextStyle(
                      color: _colors.text,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  NameText(
                    '${block.courseCode} · ${block.courseName}',
                    style: TextStyle(color: _colors.secondaryText, fontSize: 9),
                  ),
                ],
              ),
            ),
            Text(
              tr('{n} min', {'n': block.durationMinutes}),
              style: TextStyle(
                color: _colors.primary,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _empty(String text) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _card(),
    child: Text(
      text,
      style: TextStyle(color: _colors.secondaryText, fontSize: 11, height: 1.4),
    ),
  );

  Future<void> _generate() async {
    final hours = int.tryParse(_hours.text);
    if (hours == null || hours < 1 || hours > 40) {
      setState(() => _error = 'Enter a number of hours from 1 to 40.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final success = await _controller.generate(hours);
    if (!mounted) return;
    showNotice(
      context,
      success
          ? 'Study plan saved.'
          : _controller.errorMessage ?? 'Could not create your study plan.',
      success: success,
    );
    setState(() {
      _loading = false;
      _plan = _controller.plan;
      _error = _controller.errorMessage;
      if (success && _plan != null) {
        _selectedDay = _plan!.blocks.firstOrNull?.date ?? _plan!.weekStartDate;
      }
    });
  }

  BoxDecoration _card() => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.circular(15),
    border: Border.all(color: _colors.border),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .03),
        blurRadius: 9,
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

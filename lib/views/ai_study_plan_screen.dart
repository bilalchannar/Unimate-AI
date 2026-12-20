import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/study_plan_controller.dart';
import '../models/study_plan_model.dart';
import '../theme/app_colors.dart';
import '../widgets/main_bottom_navigation.dart';

class AiStudyPlanScreen extends StatefulWidget {
  const AiStudyPlanScreen({super.key});

  @override
  State<AiStudyPlanScreen> createState() => _AiStudyPlanScreenState();
}

class _AiStudyPlanScreenState extends State<AiStudyPlanScreen> {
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
                        const Text('PERSONALIZED PLANNING', style: _eyebrow),
                        const SizedBox(height: 4),
                        const Text('Study Plan', style: _title),
                        const SizedBox(height: 2),
                        const Text(
                          'A weekly schedule built around your classes.',
                          style: _subtitle,
                        ),
                        const SizedBox(height: 13),
                        if (_plan == null)
                          _empty(
                            _error ?? 'Generate a study plan from your saved courses, upcoming tasks, and quiz results.',
                          )
                        else
                          _summaryCard(_plan!),
                        const SizedBox(height: 13),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Available hours per week',
                                style: TextStyle(
                                  color: AppColors.primaryText,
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
                                decoration: const InputDecoration(
                                  isDense: true,
                                  suffixText: 'hrs',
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
                            label: const Text('Regenerate'),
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
                              _error!,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        if (_plan != null) ...[
                          const SizedBox(height: 15),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Weekly timetable',
                                  style: TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '${DateFormat('MMM d').format(_monday)}–${DateFormat('d').format(_monday.add(const Duration(days: 6)))}',
                                style: const TextStyle(
                                  color: AppColors.secondaryText,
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
                              'No study blocks planned for ${DateFormat('EEEE').format(_selectedDay)}.',
                            )
                          else
                            ..._dayBlocks.map(_blockCard),
                          const SizedBox(height: 10),
                          const Text(
                            'Rule-based plan from saved academic data. Scheduled classes are excluded when generating the plan.',
                            style: TextStyle(
                              color: AppColors.secondaryText,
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
              const Text(
                'UNIMATE STUDY PLAN',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .8,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${plan.blocks.length} blocks · ${(plan.totalStudyMinutes / 60).toStringAsFixed(0)} hours',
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
            padding: const EdgeInsets.only(right: 4),
            child: InkWell(
              onTap: () => setState(() => _selectedDay = date),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat('E').format(date)[0],
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : AppColors.secondaryText,
                        fontSize: 9,
                      ),
                    ),
                    Text(
                      DateFormat('d').format(date),
                      style: TextStyle(
                        color: selected ? Colors.white : AppColors.primaryText,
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
          backgroundColor: Colors.white,
          title: Text(block.topic),
          content: Text(
            '${block.courseName} (${block.courseCode})\n${DateFormat('EEEE, MMM d').format(block.date)} at ${block.startTime}\n${block.durationMinutes} minutes · ${block.priority} priority',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFDCE4F0)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 56,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('EEE').format(block.date),
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    block.startTime,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 3,
              height: 28,
              decoration: BoxDecoration(
                color: block.priority == 'High'
                    ? AppColors.primary
                    : AppColors.accent,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    block.topic,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${block.courseCode} · ${block.courseName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${block.durationMinutes} min',
              style: const TextStyle(
                color: AppColors.primary,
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
      style: const TextStyle(
        color: AppColors.secondaryText,
        fontSize: 11,
        height: 1.4,
      ),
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
    color: Colors.white,
    borderRadius: BorderRadius.circular(15),
    border: Border.all(color: const Color(0xFFDCE4F0)),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: .03),
        blurRadius: 9,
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

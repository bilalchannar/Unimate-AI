import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/tr.dart';
import '../models/student_plan.dart';
import '../models/weekly_report_model.dart';
import '../routes/app_routes.dart';
import '../services/plan_service.dart';
import '../services/weekly_report_service.dart';
import '../theme/app_palette.dart';
import '../widgets/app_notice.dart';
import '../widgets/custom_button.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/icon_badge.dart';
import '../widgets/main_bottom_navigation.dart';
import '../widgets/plan_prompt.dart';
import '../widgets/rich_content.dart';
import '../widgets/unimate_logo.dart';

/// What the AI says about the student's week. One report for each week.
class WeeklyReportScreen extends StatefulWidget {
  const WeeklyReportScreen({super.key});

  @override
  State<WeeklyReportScreen> createState() => _WeeklyReportScreenState();
}

class _WeeklyReportScreenState extends State<WeeklyReportScreen> {
  AppPalette get _colors => AppPalette.of(context);
  final _service = WeeklyReportService();
  List<WeeklyReportModel> _reports = [];
  StudentPlan? _plan;
  int _selected = 0;
  bool _loading = true;
  bool _failed = false;
  bool _writing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final (reports, plan) = await (
        _service.getReports(),
        const PlanService().load(),
      ).wait;
      _reports = reports;
      _plan = plan;
      _selected = 0;
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  bool get _hasThisWeek =>
      _reports.isNotEmpty &&
      DateUtils.isSameDay(
        _reports.first.weekStart,
        WeeklyReportService.mondayOf(DateTime.now()),
      );
  bool get _isIncluded => (_plan?.offer.limits['reports'] ?? 0) > 0;

  Future<void> _write() async {
    setState(() => _writing = true);
    Object? problem;
    try {
      await _service.create();
      final reports = await _service.getReports();
      if (mounted) {
        setState(() {
          _reports = reports;
          _selected = 0;
        });
        showNotice(context, 'Your weekly report is ready.', success: true);
      }
    } catch (error) {
      problem = error;
    }
    if (!mounted) return;
    setState(() => _writing = false);
    if (problem != null) {
      await showProblem(
        context,
        problem,
        'Your weekly report could not be made. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _colors.background,
    body: BrandedArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: tr('Back'),
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go(AppRoutes.courses),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Text(
                      tr('LEARNING INSIGHTS'),
                      style: TextStyle(
                        color: _colors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: trSpacing(.8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  tr('Weekly report'),
                  style: TextStyle(
                    color: _colors.text,
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tr('Your quizzes, deadlines and attendance, in plain words.'),
                  style: TextStyle(color: _colors.secondaryText, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ..._content(),
              ],
            ),
          ),
          const MainBottomNavigation(selectedIndex: 1),
        ],
      ),
    ),
  );

  List<Widget> _content() {
    if (_loading) {
      return const [
        Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_failed) {
      return [
        EmptyStateWidget.failed(
          message: tr(
            'Your weekly reports could not be loaded. Check your connection and try again.',
          ),
          onRetry: _load,
        ),
      ];
    }
    return [
      if (_plan == null)
        EmptyStateWidget(
          icon: Icons.auto_graph_rounded,
          message: tr('Weekly reports are not available yet.'),
        )
      else if (!_isIncluded)
        EmptyStateWidget(
          icon: Icons.auto_graph_rounded,
          message: tr(
            'The weekly report is part of the Pro plan. It sums up your week and says what to do next.',
          ),
          action: OutlinedButton(
            onPressed: () => context.push(AppRoutes.plans),
            child: Text(tr('See plans')),
          ),
        )
      else if (_hasThisWeek)
        Text(
          tr('You can make the next report on Monday.'),
          style: TextStyle(color: _colors.secondaryText, fontSize: 12.5),
        )
      else
        CustomButton(
          label: tr('Make this week’s report'),
          icon: Icons.auto_awesome,
          isLoading: _writing,
          onPressed: _write,
        ),
      const SizedBox(height: 14),
      if (_reports.isNotEmpty) ...[
        if (_reports.length > 1) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (index, report) in _reports.take(12).indexed)
                ChoiceChip(
                  label: Text(
                    trDateRange(
                      report.weekStart,
                      report.weekStart.add(const Duration(days: 6)),
                    ),
                  ),
                  selected: _selected == index,
                  onSelected: (_) => setState(() => _selected = index),
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        ..._report(_reports[_selected]),
      ],
    ];
  }

  List<Widget> _report(WeeklyReportModel report) => [
    _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trDateRange(
              report.weekStart,
              report.weekStart.add(const Duration(days: 6)),
            ),
            style: TextStyle(color: _colors.secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 4),
          RichContent(
            report.headline,
            style: TextStyle(
              color: _colors.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
          RichContent(report.summary, style: _body),
        ],
      ),
    ),
    _section(
      Icons.thumb_up_alt_outlined,
      _colors.success,
      tr('What went well'),
      report.wentWell,
    ),
    _section(
      Icons.flag_outlined,
      _colors.pick(0xFFB45309, 0xFFFBBF24),
      tr('What needs attention'),
      report.needsWork,
    ),
    _section(
      Icons.arrow_circle_up_outlined,
      _colors.primary,
      tr('Next steps'),
      report.nextSteps,
    ),
  ];

  Widget _section(
    IconData icon,
    Color color,
    String title,
    List<String> texts,
  ) => _card(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconBadge(icon, color: color, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: _colors.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        for (final text in texts)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Icon(Icons.circle, size: 5, color: color),
                ),
                const SizedBox(width: 9),
                Expanded(child: RichContent(text, style: _body)),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _card(Widget child) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _colors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _colors.border),
    ),
    child: child,
  );

  TextStyle get _body =>
      TextStyle(color: _colors.text, fontSize: 13, height: 1.5);
}

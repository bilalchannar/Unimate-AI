import '../l10n/tr.dart';
import '../widgets/unimate_logo.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/dashboard_controller.dart';
import '../routes/app_routes.dart';
import '../services/app_preferences.dart';
import '../services/notification_service.dart';
import '../services/reminders.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../widgets/main_bottom_navigation.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _controller = DashboardController();

  ColorScheme get _colors => Theme.of(context).colorScheme;
  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    await _controller.load();
    if (!mounted) return;

    if (!_controller.hasCurrentUser) {
      context.go(AppRoutes.login);
      return;
    }
    if (_controller.errorMessage == null &&
        _controller.studentProfile?.profileCompleted != true) {
      context.go(AppRoutes.profileSetup);
      return;
    }
    setState(() {});
    final route = NotificationService.instance.takeLaunchRoute();
    if (route != null) context.go(route);
    // Browsers only allow the question right after a tap, so there it is
    // asked when a task is saved.
    if (!kIsWeb &&
        _controller.deadlines.isNotEmpty &&
        AppPreferences.instance.deadlineAlerts) {
      await NotificationService.instance.askOnce();
    }
  }

  Widget _events(bool classes) {
    final items = classes ? _controller.classes : _controller.deadlines;
    if (items.isEmpty) {
      return _emptySection(
        icon: classes
            ? Icons.calendar_today_outlined
            : Icons.event_note_outlined,
        message: classes
            ? tr('No classes scheduled for today.')
            : tr('No pending deadlines.'),
      );
    }
    return Container(
      decoration: _cardDecoration(),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (final t in items.take(3))
              ListTile(
                title: Text(t.title),
                subtitle: Text(
                  trJoin([t.courseCode, trDate('MMM d, h:mm a', t.dueDate)]),
                ),
                onTap: () => context.go(
                  classes ? AppRoutes.classTimetable : AppRoutes.planner,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openNotifications() {
    final now = DateTime.now();
    final upcoming = [
      for (final task in _controller.deadlines)
        if (task.dueDate.isAfter(now)) task,
    ]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        icon: Icon(Icons.notifications_none, color: _colors.primary),
        title: Text(tr('Notifications')),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: upcoming.isEmpty
                ? Text(tr('No pending deadlines.'))
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final task in upcoming.take(20))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(task.title),
                          subtitle: Text(
                            '${deadlineTitle(task.taskType, task.dueDate.difference(now))}\n'
                            '${trDate('EEE, MMM d, h:mm a', task.dueDate)}',
                          ),
                        ),
                    ],
                  ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr('Close')),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.push(AppRoutes.settings);
            },
            child: Text(tr('Reminder settings')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: BrandedArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 640),
            child: _controller.isLoading
                ? Center(
                    child: CircularProgressIndicator(color: _colors.primary),
                  )
                : _controller.errorMessage != null
                ? _errorState()
                : Column(
                    children: [
                      Expanded(
                        child: RefreshIndicator(
                          color: _colors.primary,
                          onRefresh: _loadDashboard,
                          child: ListView(
                            padding: EdgeInsets.fromLTRB(24, 10, 24, 20),
                            children: [
                              _header(),
                              if (_controller.warning != null)
                                Text(tr(_controller.warning!)),
                              SizedBox(height: 12),
                              _academicOverview(),
                              SizedBox(height: 18),
                              _sectionHeading(
                                title: tr("Today's classes"),
                                action: tr('View all'),
                                onTap: () =>
                                    context.go(AppRoutes.classTimetable),
                              ),
                              SizedBox(height: 8),
                              _events(true),
                              SizedBox(height: 18),
                              _sectionHeading(
                                title: tr('Upcoming deadlines'),
                                action: tr('See all'),
                                onTap: () => context.go(AppRoutes.planner),
                              ),
                              SizedBox(height: 8),
                              _events(false),
                              SizedBox(height: 18),
                              _attendanceOverview(),
                              SizedBox(height: 16),
                              _studyCompanionCard(),
                            ],
                          ),
                        ),
                      ),
                      MainBottomNavigation(selectedIndex: 0),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final now = DateTime.now();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('{greeting}, {name}', {
                  'greeting': tr(_controller.greetingFor(now)),
                  'name': _controller.studentName,
                }),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _colors.onSurface,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 3),
              Text(
                trDate('EEEE, MMMM d', now),
                style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 13),
              ),
            ],
          ),
        ),
        SizedBox(width: 12),
        Material(
          color: _colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: _colors.outlineVariant),
          ),
          child: IconButton(
            tooltip: tr('Notifications'),
            onPressed: _openNotifications,
            icon: Icon(
              Icons.notifications_none,
              color: _colors.onSurface,
              size: 21,
            ),
          ),
        ),
      ],
    );
  }

  Widget _academicOverview() {
    final student = _controller.studentProfile!;
    final hasAcademicRecord = student.gpa != null || student.cgpa != null;
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('ACADEMIC OVERVIEW'),
            style: TextStyle(
              color: _colors.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: trSpacing(0.15),
            ),
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _academicMetric(tr('GPA'), _formatGrade(student.gpa)),
              ),
              Container(
                height: 44,
                width: 1,
                color: AppPalette.of(context).divider,
                margin: EdgeInsets.symmetric(horizontal: 16),
              ),
              Expanded(
                child: _academicMetric(tr('CGPA'), _formatGrade(student.cgpa)),
              ),
            ],
          ),
          if (!hasAcademicRecord) ...[
            SizedBox(height: 7),
            Text(
              tr('No academic records yet.'),
              style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _academicMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: _colors.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: _colors.onSurface,
            fontSize: 23,
            height: 1.1,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  String _formatGrade(double? value) =>
      value == null ? '—' : value.toStringAsFixed(2);

  Widget _sectionHeading({
    required String title,
    required String action,
    required VoidCallback onTap,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: _colors.onSurface,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            minimumSize: Size.zero,
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            action,
            style: TextStyle(
              color: _colors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptySection({required IconData icon, required String message}) {
    return Container(
      constraints: BoxConstraints(minHeight: 70),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppPalette.of(context).tint,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: _colors.primary, size: 19),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _attendanceOverview() {
    final student = _controller.studentProfile!;
    final hasData = _controller.hasAttendanceData;
    final percent = _controller.attendancePercent;
    final attendanceLabel = hasData ? '${(percent * 100).round()}%' : '—';
    final classesLabel = hasData
        ? tr('{n} of {total} classes attended', {
            'n': student.attendedClasses ?? 0,
            'total': student.totalClasses ?? 0,
          })
        : tr('No attendance records yet');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr('Attendance overview'),
          style: TextStyle(
            color: _colors.onSurface,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 8),
        Container(
          padding: EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('Overall attendance'),
                      style: TextStyle(
                        color: _colors.onSurface,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    attendanceLabel,
                    style: TextStyle(
                      color: hasData
                          ? AppPalette.of(context).success
                          : _colors.onSurfaceVariant,
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 3),
              Text(
                classesLabel,
                style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 11),
              ),
              SizedBox(height: 9),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: percent,
                  minHeight: 5,
                  backgroundColor: AppPalette.of(context).track,
                  color: AppPalette.of(context).success,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _studyCompanionCard() {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: () => context.go(AppRoutes.aiStudyPlan),
        borderRadius: BorderRadius.circular(17),
        child: Ink(
          padding: EdgeInsets.fromLTRB(16, 13, 16, 14),
          decoration: BoxDecoration(
            gradient: AppColors.signatureGradient,
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.auto_awesome,
                      color: AppColors.primary,
                      size: 18,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    tr('YOUR STUDY PLAN'),
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: trSpacing(0.15),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 7),
              Text(
                tr('What should I study today?'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 2),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tr('Get a plan tailored to your classes.'),
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  Icon(Icons.arrow_forward, color: Colors.white, size: 20),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              color: _colors.onSurfaceVariant,
              size: 38,
            ),
            SizedBox(height: 12),
            Text(
              tr(_controller.errorMessage!),
              textAlign: TextAlign.center,
              style: TextStyle(color: _colors.onSurface),
            ),
            SizedBox(height: 12),
            TextButton.icon(
              onPressed: () {
                setState(() => _controller.isLoading = true);
                _loadDashboard();
              },
              icon: Icon(Icons.refresh),
              label: Text(tr('Try again')),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: _colors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _colors.outlineVariant),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.035),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    );
  }
}

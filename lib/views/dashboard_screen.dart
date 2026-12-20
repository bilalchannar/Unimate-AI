import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../controllers/dashboard_controller.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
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
  }

  Widget _events(bool classes) {
    final items = classes ? _controller.classes : _controller.deadlines;
    if (items.isEmpty) {
      return _emptySection(
        icon: classes
            ? Icons.calendar_today_outlined
            : Icons.event_note_outlined,
        message: classes
            ? 'No classes scheduled for today.'
            : 'No pending deadlines.',
      );
    }
    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          for (final t in items.take(3))
            ListTile(
              title: Text(t.title),
              subtitle: Text(
                '${t.courseCode} · ${DateFormat('MMM d, h:mm a').format(t.dueDate)}',
              ),
              onTap: () => context.go(
                classes ? AppRoutes.classTimetable : AppRoutes.planner,
              ),
            ),
        ],
      ),
    );
  }

  void _openNotifications() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Theme.of(context).colorScheme.surface,
        icon: const Icon(Icons.notifications_none, color: AppColors.primary),
        title: const Text('Notifications'),
        content: SingleChildScrollView(
          child: Text(
            _controller.deadlines.isEmpty
                ? 'No pending deadlines.'
                : _controller.deadlines
                      .map(
                        (t) =>
                            '${t.title} · ${DateFormat('MMM d, h:mm a').format(t.dueDate)}',
                      )
                      .join('\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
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
                                Text(_controller.warning!),
                              SizedBox(height: 12),
                              _academicOverview(),
                              SizedBox(height: 18),
                              _sectionHeading(
                                title: "Today's classes",
                                action: 'View all',
                                onTap: () =>
                                    context.go(AppRoutes.classTimetable),
                              ),
                              SizedBox(height: 8),
                              _events(true),
                              SizedBox(height: 18),
                              _sectionHeading(
                                title: 'Upcoming deadlines',
                                action: 'See all',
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
                '${_controller.greetingFor(now)}, ${_controller.studentName}',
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
                DateFormat('EEEE, MMMM d').format(now),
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
          child: InkWell(
            onTap: _openNotifications,
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 42,
              height: 42,
              child: Icon(
                Icons.notifications_none,
                color: _colors.onSurface,
                size: 21,
              ),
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
            'ACADEMIC OVERVIEW',
            style: TextStyle(
              color: _colors.onSurfaceVariant,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.15,
            ),
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _academicMetric('GPA', _formatGrade(student.gpa)),
              ),
              Container(
                height: 44,
                width: 1,
                color: Color(0xFFE2E8F0),
                margin: EdgeInsets.symmetric(horizontal: 16),
              ),
              Expanded(
                child: _academicMetric('CGPA', _formatGrade(student.cgpa)),
              ),
            ],
          ),
          if (!hasAcademicRecord) ...[
            SizedBox(height: 7),
            Text(
              'No academic records yet.',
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
              color: Color(0xFFF0EFFF),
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
        ? '${student.attendedClasses} of ${student.totalClasses} classes attended'
        : 'No attendance records yet';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Attendance overview',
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
                      'Overall attendance',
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
                          ? AppColors.success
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
                  backgroundColor: Color(0xFFE8EEF5),
                  color: AppColors.success,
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
                      color: _colors.primary,
                      size: 18,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'YOUR STUDY PLAN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.15,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 7),
              Text(
                'What should I study today?',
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
                      'Get a plan tailored to your classes.',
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
              _controller.errorMessage!,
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
              label: Text('Try again'),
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

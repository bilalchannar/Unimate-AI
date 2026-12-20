import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../controllers/auth_controller.dart';
import '../models/student_model.dart';
import '../routes/app_routes.dart';
import '../services/app_preferences.dart';
import '../theme/app_colors.dart';
import '../widgets/academic_header.dart';
import '../widgets/main_bottom_navigation.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _auth = AuthController();
  StudentModel? _student;
  bool _loggingOut = false;

  ColorScheme get _colors => Theme.of(context).colorScheme;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _student = await _auth.loadCurrentStudentProfile();
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _logout() async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to sign in again to access your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => _loggingOut = true);
    try {
      await _auth.signOut();
      if (mounted) context.go(AppRoutes.login);
    } catch (_) {
      if (mounted) {
        setState(() => _loggingOut = false);
        _message('Could not log out. Please try again.');
      }
    }
  }

  Future<void> _chooseLanguage() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'App language',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            for (final language in ['English', 'Urdu', 'Roman Urdu'])
              ListTile(
                title: Text(language),
                trailing: AppPreferences.instance.language == language
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(context, language),
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Text(
                'The app interface is currently available in English. This choice is saved for future localization.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
    if (chosen != null) await AppPreferences.instance.setLanguage(chosen);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppPreferences.instance,
    builder: (context, _) => Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AcademicHeader(semester: _student?.currentSemester ?? ''),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 20),
                children: [
                  Text('STUDENT ACCOUNT', style: _eyebrow),
                  SizedBox(height: 4),
                  Text('Settings', style: _title),
                  SizedBox(height: 2),
                  Text(
                    'Choose how UniMate AI works for you.',
                    style: _subtitle,
                  ),
                  SizedBox(height: 18),
                  Text('Appearance', style: _section),
                  SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.all(11),
                    decoration: _card,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'App theme',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 8),
                        Container(
                          padding: EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: _colors.surfaceContainer,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Row(
                            children: [
                              _themeOption(
                                ThemeMode.light,
                                Icons.wb_sunny_outlined,
                                'Light',
                              ),
                              _themeOption(
                                ThemeMode.dark,
                                Icons.dark_mode_outlined,
                                'Dark',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 18),
                  Text('Reminders', style: _section),
                  SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    decoration: _card,
                    child: Column(
                      children: [
                        _toggle(
                          Icons.notifications_none,
                          'Deadline alerts',
                          'Assignments, quizzes and exams',
                          AppPreferences.instance.deadlineAlerts,
                          AppPreferences.instance.setDeadlineAlerts,
                        ),
                        Divider(height: 1),
                        _toggle(
                          Icons.calendar_month_outlined,
                          'Study plan nudges',
                          'Reminders before study blocks',
                          AppPreferences.instance.studyPlanNudges,
                          AppPreferences.instance.setStudyPlanNudges,
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(top: 7),
                    child: Text(
                      'Reminder preferences are saved, but scheduled notifications are not enabled yet.',
                      style: TextStyle(
                        color: _colors.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  SizedBox(height: 18),
                  Text('Language', style: _section),
                  SizedBox(height: 8),
                  Material(
                    color: _colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: _chooseLanguage,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 14,
                        ),
                        decoration: _card,
                        child: Row(
                          children: [
                            Icon(Icons.language, color: _colors.primary),
                            SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                'App language',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              AppPreferences.instance.language,
                              style: TextStyle(
                                color: _colors.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: _colors.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 15),
                  SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: _loggingOut ? null : _logout,
                      icon: _loggingOut
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.logout, size: 17),
                      label: Text('Log out'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _colors.onErrorContainer,
                        backgroundColor: _colors.errorContainer,
                        side: BorderSide(color: Color(0xFFFECACA)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            MainBottomNavigation(selectedIndex: 4),
          ],
        ),
      ),
    ),
  );

  Widget _themeOption(ThemeMode mode, IconData icon, String title) {
    final selected = AppPreferences.instance.themeMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => AppPreferences.instance.setThemeMode(mode),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _colors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? _colors.primary : _colors.onSurfaceVariant,
              ),
              SizedBox(width: 5),
              Text(
                title,
                style: TextStyle(
                  color: selected ? _colors.primary : _colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              if (selected)
                Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Icon(Icons.check, size: 14, color: _colors.primary),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggle(
    IconData icon,
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) => Padding(
    padding: EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Icon(icon, color: _colors.primary, size: 20),
        SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              Text(
                subtitle,
                style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 11),
              ),
            ],
          ),
        ),
        Switch.adaptive(
          value: value,
          onChanged: onChanged,
          activeTrackColor: _colors.primary,
        ),
      ],
    ),
  );
  void _message(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
  BoxDecoration get _card => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.all(Radius.circular(14)),
    border: Border.fromBorderSide(BorderSide(color: _colors.outlineVariant)),
  );
  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
  );
  TextStyle get _title => TextStyle(
    color: _colors.onSurface,
    fontSize: 29,
    fontWeight: FontWeight.w700,
    height: 1.15,
  );
  TextStyle get _subtitle =>
      TextStyle(color: _colors.onSurfaceVariant, fontSize: 14);
  TextStyle get _section => TextStyle(
    color: _colors.onSurface,
    fontSize: 19,
    fontWeight: FontWeight.w700,
  );
}

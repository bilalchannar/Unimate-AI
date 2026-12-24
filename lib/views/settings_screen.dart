import '../l10n/tr.dart';
import '../services/notification_service.dart';
import '../widgets/app_notice.dart';

import 'package:flutter/foundation.dart';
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

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  final _auth = AuthController();
  final _notifications = NotificationService.instance;
  NotificationAccess? _access;
  bool _mayBeLate = false;
  StudentModel? _student;
  bool _loggingOut = false;

  ColorScheme get _colors => Theme.of(context).colorScheme;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _checkAccess();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The student may be back from the phone's notification settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkAccess();
  }

  Future<void> _checkAccess() async {
    final access = await _notifications.access();
    final late = await _notifications.mayBeLate();
    if (mounted) {
      setState(() {
        _access = access;
        _mayBeLate = late;
      });
    }
  }

  Future<void> _allowNotifications() async {
    final granted = await _notifications.requestAccess();
    await _checkAccess();
    if (!granted && mounted && kIsWeb) {
      _message(
        'Notifications are blocked. Allow them for this site in your browser settings.',
      );
    }
  }

  Future<void> _setReminder(Future<void> action, bool on) async {
    await _saveSetting(action);
    if (on && _access == NotificationAccess.notGranted) {
      await _allowNotifications();
    }
  }

  Future<void> _load() async {
    try {
      _student = await _auth.loadCurrentStudentProfile();
    } catch (_) {
      if (mounted) {
        showNotice(
          context,
          'Could not load your profile settings. Check your connection and retry.',
        );
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _logout() async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Log out?')),
        content: Text(
          tr('You will need to sign in again to access your account.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Log out')),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => _loggingOut = true);
    try {
      await _auth.signOut();
      if (mounted) {
        _message('Signed out.', success: true);
        context.go(AppRoutes.login);
      }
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
            Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                tr('App language'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            for (final language in ['English', 'Urdu', 'Roman Urdu'])
              ListTile(
                title: Text(language == 'Urdu' ? 'اردو' : language),
                trailing: AppPreferences.instance.language == language
                    ? const Icon(Icons.check, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(context, language),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (chosen != null) {
      await _saveSetting(AppPreferences.instance.setLanguage(chosen));
    }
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
                  Text(tr('STUDENT ACCOUNT'), style: _eyebrow),
                  SizedBox(height: 4),
                  Text(tr('Settings'), style: _title),
                  SizedBox(height: 2),
                  Text(
                    tr('Choose how UniMate AI works for you.'),
                    style: _subtitle,
                  ),
                  SizedBox(height: 18),
                  ListTile(
                    leading: const Icon(Icons.lock_outline),
                    title: Text(tr('Change password')),
                    onTap: () => context.push(AppRoutes.resetPassword),
                  ),
                  Text(tr('Appearance'), style: _section),
                  SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.all(11),
                    decoration: _card,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('App theme'),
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
                                tr('Light'),
                              ),
                              _themeOption(
                                ThemeMode.dark,
                                Icons.dark_mode_outlined,
                                tr('Dark'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 18),
                  Text(tr('Reminders'), style: _section),
                  SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    decoration: _card,
                    child: Column(
                      children: [
                        _toggle(
                          Icons.notifications_none,
                          tr('Deadline alerts'),
                          tr(
                            '24, 12, 6, 2 and 1 hour before assignments, quizzes and exams',
                          ),
                          AppPreferences.instance.deadlineAlerts,
                          (value) => _setReminder(
                            AppPreferences.instance.setDeadlineAlerts(value),
                            value,
                          ),
                        ),
                        Divider(height: 1),
                        _toggle(
                          Icons.calendar_month_outlined,
                          tr('Study plan nudges'),
                          tr('10 minutes before each study block'),
                          AppPreferences.instance.studyPlanNudges,
                          (value) => _setReminder(
                            AppPreferences.instance.setStudyPlanNudges(value),
                            value,
                          ),
                        ),
                        Divider(height: 1),
                        _toggle(
                          Icons.school_outlined,
                          tr('Class reminders'),
                          tr('15 minutes before each class'),
                          AppPreferences.instance.classReminders,
                          (value) => _setReminder(
                            AppPreferences.instance.setClassReminders(value),
                            value,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _notificationStatus(),
                  SizedBox(height: 18),
                  Text(tr('Language'), style: _section),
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
                                tr('App language'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              AppPreferences.instance.language == 'Urdu'
                                  ? 'اردو'
                                  : AppPreferences.instance.language,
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
                      label: Text(tr('Log out')),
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

  Widget _notificationStatus() {
    final (text, action, onPressed) = switch (_access) {
      null => ('', null, null),
      NotificationAccess.unsupported => (
        tr(
          'Notifications are not available here. Reminders still show inside the app.',
        ),
        null,
        null,
      ),
      NotificationAccess.notGranted => (
        tr('Notifications are turned off for UniMate.'),
        tr('Allow notifications'),
        _allowNotifications,
      ),
      NotificationAccess.granted when kIsWeb => (
        tr(
          'Reminders arrive while UniMate is open in this browser. The Android app also delivers them when it is closed.',
        ),
        null,
        null,
      ),
      NotificationAccess.granted when _mayBeLate => (
        tr('Your phone may deliver reminders a few minutes late.'),
        tr('Allow exact timing'),
        _notifications.allowExactTiming,
      ),
      NotificationAccess.granted => (
        tr('Reminders arrive even when the app is closed.'),
        null,
        null,
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: TextStyle(color: _colors.onSurfaceVariant, fontSize: 11),
          ),
          if (action != null)
            TextButton(onPressed: onPressed, child: Text(action)),
        ],
      ),
    );
  }

  Widget _themeOption(ThemeMode mode, IconData icon, String title) {
    final selected = AppPreferences.instance.themeMode == mode;
    return Expanded(
      child: InkWell(
        onTap: () => _saveSetting(AppPreferences.instance.setThemeMode(mode)),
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
                  padding: EdgeInsetsDirectional.only(start: 4),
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
    child: MergeSemantics(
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
                  style: TextStyle(
                    color: _colors.onSurfaceVariant,
                    fontSize: 11,
                  ),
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
    ),
  );
  Future<void> _saveSetting(Future<void> action) async {
    try {
      await action;
      if (mounted) _message('Settings saved.', success: true);
    } catch (_) {
      if (mounted) _message('Could not save settings. Try again.');
    }
  }

  void _message(String value, {bool success = false}) =>
      showNotice(context, value, success: success);
  BoxDecoration get _card => BoxDecoration(
    color: _colors.surface,
    borderRadius: BorderRadius.all(Radius.circular(14)),
    border: Border.fromBorderSide(BorderSide(color: _colors.outlineVariant)),
  );
  TextStyle get _eyebrow => TextStyle(
    color: _colors.primary,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: trSpacing(1.2),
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

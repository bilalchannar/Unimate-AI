import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences extends ChangeNotifier {
  AppPreferences._();
  static final AppPreferences instance = AppPreferences._();

  ThemeMode _themeMode = ThemeMode.light;
  bool _deadlineAlerts = true;
  bool _studyPlanNudges = false;
  bool _classReminders = false;
  String _language = 'English';

  ThemeMode get themeMode => _themeMode;
  bool get deadlineAlerts => _deadlineAlerts;
  bool get studyPlanNudges => _studyPlanNudges;
  bool get classReminders => _classReminders;
  String get language => _language;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _themeMode = prefs.getString('themeMode') == 'dark'
        ? ThemeMode.dark
        : ThemeMode.light;
    _deadlineAlerts = prefs.getBool('deadlineAlertsEnabled') ?? true;
    _studyPlanNudges = prefs.getBool('studyPlanNudgesEnabled') ?? false;
    _classReminders = prefs.getBool('classRemindersEnabled') ?? false;
    _language = prefs.getString('selectedLanguage') ?? 'English';
  }

  Future<void> setThemeMode(ThemeMode value) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      'themeMode',
      value == ThemeMode.dark ? 'dark' : 'light',
    );
    if (!saved) throw StateError('Save failed.');
    _themeMode = value;
    notifyListeners();
  }

  Future<void> setDeadlineAlerts(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setBool('deadlineAlertsEnabled', value);
    if (!saved) throw StateError('Save failed.');
    _deadlineAlerts = value;
    notifyListeners();
  }

  Future<void> setStudyPlanNudges(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setBool('studyPlanNudgesEnabled', value);
    if (!saved) throw StateError('Save failed.');
    _studyPlanNudges = value;
    notifyListeners();
  }

  Future<void> setClassReminders(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setBool('classRemindersEnabled', value);
    if (!saved) throw StateError('Save failed.');
    _classReminders = value;
    notifyListeners();
  }

  Future<void> setLanguage(String value) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString('selectedLanguage', value);
    if (!saved) throw StateError('Save failed.');
    _language = value;
    notifyListeners();
  }
}

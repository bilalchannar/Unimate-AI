import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences extends ChangeNotifier {
  AppPreferences._();
  static final AppPreferences instance = AppPreferences._();

  ThemeMode _themeMode = ThemeMode.light;
  bool _deadlineAlerts = true;
  bool _studyPlanNudges = false;
  String _language = 'English';

  ThemeMode get themeMode => _themeMode;
  bool get deadlineAlerts => _deadlineAlerts;
  bool get studyPlanNudges => _studyPlanNudges;
  String get language => _language;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _themeMode = prefs.getString('themeMode') == 'dark'
        ? ThemeMode.dark
        : ThemeMode.light;
    _deadlineAlerts = prefs.getBool('deadlineAlertsEnabled') ?? true;
    _studyPlanNudges = prefs.getBool('studyPlanNudgesEnabled') ?? false;
    _language = prefs.getString('selectedLanguage') ?? 'English';
  }

  Future<void> setThemeMode(ThemeMode value) async {
    _themeMode = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'themeMode',
      value == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  Future<void> setDeadlineAlerts(bool value) async {
    _deadlineAlerts = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('deadlineAlertsEnabled', value);
  }

  Future<void> setStudyPlanNudges(bool value) async {
    _studyPlanNudges = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('studyPlanNudgesEnabled', value);
  }

  Future<void> setLanguage(String value) async {
    _language = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedLanguage', value);
  }
}

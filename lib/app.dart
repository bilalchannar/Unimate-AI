import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'l10n/tr.dart';
import 'l10n/urdu_calendar.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';
import 'services/app_preferences.dart';
import 'widgets/empty_state_widget.dart';

class UniMateApp extends StatefulWidget {
  const UniMateApp({super.key});

  @override
  State<UniMateApp> createState() => _UniMateAppState();
}

class _UniMateAppState extends State<UniMateApp> {
  final _preferences = AppPreferences.instance;
  late String _language = _preferences.language;

  @override
  void initState() {
    super.initState();
    _preferences.addListener(_update);
  }

  @override
  void dispose() {
    _preferences.removeListener(_update);
    super.dispose();
  }

  void _update() {
    setState(() {});
    if (_language == _preferences.language) return;
    _language = _preferences.language;
    // Open screens read their text while building, so each one is built again.
    // They keep what the student typed and where they had scrolled to.
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    context.visitChildElements(rebuild);
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'UniMate',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: _preferences.themeMode,
    // Urdu is laid out from right to left. Roman Urdu uses English letters.
    locale: Locale(_language == 'Urdu' ? 'ur' : 'en'),
    supportedLocales: const [Locale('en'), Locale('ur')],
    localizationsDelegates: const [
      UrduCalendar.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    routerConfig: AppRoutes.router,
  );
}

/// Shown when the app cannot start, instead of a screen that stays empty.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({required this.onRetry, super.key});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: Scaffold(
      body: Center(
        child: EmptyStateWidget.failed(
          message: tr('UniMate could not start. Please try again.'),
          onRetry: onRetry,
        ),
      ),
    ),
  );
}

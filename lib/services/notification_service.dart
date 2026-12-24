import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n/tr.dart';
import '../models/planner_task_model.dart';
import '../models/study_plan_model.dart';
import 'app_preferences.dart';
import 'planner_service.dart';
import 'reminders.dart';
import 'student_store.dart';
import 'study_plan_service.dart';

enum NotificationAccess { granted, notGranted, unsupported }

/// The planner data that reminders are made from.
typedef ReminderSource = ({
  String owner,
  List<PlannerTaskModel> tasks,
  List<StudyBlockModel> blocks,
});

/// Keeps the device's reminders in step with the planner, the study plan and
/// the settings.
///
/// Phones deliver scheduled notifications even when the app is closed. A
/// browser cannot do that, so on the web reminders come while a tab is open,
/// and the ones missed in between are shown on the next visit.
class NotificationService with WidgetsBindingObserver {
  NotificationService({
    Future<ReminderSource?> Function()? load,
    this.isWeb = kIsWeb,
  }) : _load = load ?? _loadFromStore;
  static final instance = NotificationService();

  final Future<ReminderSource?> Function() _load;
  final bool isWeb;
  final _plugin = FlutterLocalNotificationsPlugin();

  /// Opens a screen when a notification is tapped.
  void Function(String route)? onOpen;

  /// Shows reminders inside the app.
  void Function(List<Reminder> reminders)? onBanner;

  /// The screen to show first when a notification started the app.
  String? _launchRoute;
  String? takeLaunchRoute() {
    final route = _launchRoute;
    _launchRoute = null;
    return route;
  }

  bool _ready = false;
  bool _refreshing = false;
  bool _refreshAgain = false;
  bool? _exact;
  Timer? _soon;
  Timer? _clock;
  String? _owner;
  List<Reminder> _open = [];

  static Future<ReminderSource?> _loadFromStore() async {
    final owner = Supabase.instance.client.auth.currentUser?.id;
    if (owner == null) return null;
    final tasks = await PlannerService().getTasks();
    final plan = AppPreferences.instance.studyPlanNudges
        ? await StudyPlanService().getLatestPlan()
        : null;
    return (owner: owner, tasks: tasks, blocks: plan?.blocks ?? const []);
  }

  Future<void> start() async {
    await initialize();
    WidgetsBinding.instance.addObserver(this);
    StudentStore.changed.addListener(refreshSoon);
    AppPreferences.instance.addListener(refreshSoon);
    // Signing out clears the reminders of the student who was signed in.
    Supabase.instance.client.auth.onAuthStateChange.listen(
      (_) => refreshSoon(),
      onError: (_) {},
    );
    refreshSoon();
  }

  Future<void> initialize() async {
    try {
      _ready =
          await _plugin.initialize(
            settings: const InitializationSettings(
              android: AndroidInitializationSettings('ic_notification'),
              iOS: DarwinInitializationSettings(
                requestAlertPermission: false,
                requestBadgePermission: false,
                requestSoundPermission: false,
              ),
              web: WebInitializationSettings(),
            ),
            onDidReceiveNotificationResponse: (response) {
              final route = _routeOf(response.payload);
              if (route != null) onOpen?.call(route);
            },
          ) ??
          false;
      if (isWeb || !_ready) return;
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        _launchRoute = _routeOf(launch!.notificationResponse?.payload);
      }
    } catch (error) {
      // The app stays usable where notifications are not available.
      debugPrint('Notifications unavailable: ${error.runtimeType}');
    }
  }

  static String? _routeOf(String? payload) => payload?.split('|').first;
  static String _payload(Reminder reminder) =>
      '${reminder.route}|${reminder.at.millisecondsSinceEpoch}';

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshSoon();
  }

  /// Several changes in a row lead to one refresh.
  void refreshSoon() {
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 800), refresh);
  }

  Future<void> refresh() async {
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    try {
      final source = await _load();
      if (isWeb) {
        await _refreshOpenTab(source);
      } else if (_ready) {
        await _refreshDevice(source);
      }
    } catch (error) {
      // Offline: what is already scheduled stays in place.
      debugPrint('Reminders not refreshed: ${error.runtimeType}');
    } finally {
      _refreshing = false;
      if (_refreshAgain) {
        _refreshAgain = false;
        refreshSoon();
      }
    }
  }

  List<Reminder> _build(ReminderSource source, DateTime from) {
    final settings = AppPreferences.instance;
    return buildReminders(
      from: from,
      tasks: source.tasks,
      blocks: source.blocks,
      deadlines: settings.deadlineAlerts,
      classes: settings.classReminders,
      study: settings.studyPlanNudges,
    );
  }

  // --- Phones -------------------------------------------------------------

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void> _refreshDevice(ReminderSource? source) async {
    if (source == null) {
      await _plugin.cancelAll();
      return;
    }
    // iOS keeps at most 64 scheduled notifications, some Android phones 500.
    final limit = defaultTargetPlatform == TargetPlatform.iOS ? 60 : 400;
    final wanted = {
      for (final reminder in _build(source, DateTime.now()).take(limit))
        reminder.id: reminder,
    };
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    // The first run after a start schedules everything again, because a phone
    // drops alarms when it force-stops an app.
    final scheduleAll = _exact != exact;
    final pending = await _plugin.pendingNotificationRequests();
    final kept = <int>{};
    for (final request in pending) {
      final reminder = wanted[request.id];
      if (reminder == null) {
        await _plugin.cancel(id: request.id);
      } else if (!scheduleAll &&
          request.title == reminder.title &&
          request.body == reminder.body &&
          request.payload == _payload(reminder)) {
        kept.add(request.id);
      }
    }
    for (final MapEntry(key: id, value: reminder) in wanted.entries) {
      if (kept.contains(id) || !reminder.at.isAfter(DateTime.now())) continue;
      await _plugin.zonedSchedule(
        id: id,
        title: reminder.title,
        body: reminder.body,
        payload: _payload(reminder),
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
        notificationDetails: _details(reminder.kind),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    _exact = exact;
  }

  NotificationDetails _details(ReminderKind kind) {
    final (id, name) = switch (kind) {
      ReminderKind.deadline => ('deadlines', tr('Deadline alerts')),
      ReminderKind.lesson => ('classes', tr('Class reminders')),
      ReminderKind.study => ('study', tr('Study plan nudges')),
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        id,
        name,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
      iOS: const DarwinNotificationDetails(),
    );
  }

  // --- Browsers -----------------------------------------------------------

  static String _checkedKey(String owner) => 'remindersCheckedAt_$owner';

  Future<void> _refreshOpenTab(ReminderSource? source) async {
    _owner = source?.owner;
    if (source == null) {
      _open = [];
      _clock?.cancel();
      _clock = null;
      return;
    }
    final now = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    final checked = prefs.getInt(_checkedKey(source.owner));
    _open = _build(
      source,
      checked == null ? now : DateTime.fromMillisecondsSinceEpoch(checked),
    );
    _clock ??= Timer.periodic(const Duration(seconds: 15), (_) => deliver());
    await deliver();
  }

  /// Shows the reminders that have become due in this tab.
  @visibleForTesting
  Future<void> deliver() async {
    final owner = _owner;
    if (owner == null) return;
    final now = DateTime.now();
    final due = missedReminders(_open, now);
    _open = [
      for (final reminder in _open)
        if (reminder.at.isAfter(now)) reminder,
    ];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_checkedKey(owner), now.millisecondsSinceEpoch);
    if (due.isEmpty) return;
    onBanner?.call(due);
    if (await access() != NotificationAccess.granted) return;
    for (final reminder in due) {
      try {
        await _plugin.show(
          id: reminder.id,
          title: reminder.title,
          body: reminder.body,
          payload: _payload(reminder),
        );
      } catch (error) {
        debugPrint('Notification not shown: ${error.runtimeType}');
      }
    }
  }

  // --- Permission ---------------------------------------------------------

  WebFlutterLocalNotificationsPlugin? get _web => _plugin
      .resolvePlatformSpecificImplementation<
        WebFlutterLocalNotificationsPlugin
      >();
  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<NotificationAccess> access() async {
    if (!_ready) return NotificationAccess.unsupported;
    final granted = isWeb
        ? _web?.permissionStatus == WebNotificationPermission.granted
        : await _android?.areNotificationsEnabled() ??
              (await _ios?.checkPermissions())?.isEnabled;
    return granted == true
        ? NotificationAccess.granted
        : NotificationAccess.notGranted;
  }

  /// Whether reminders may arrive some minutes late on this phone.
  Future<bool> mayBeLate() async =>
      !isWeb &&
      _ready &&
      await _android?.canScheduleExactNotifications() == false;

  Future<void> allowExactTiming() async {
    await _android?.requestExactAlarmsPermission();
    refreshSoon();
  }

  Future<bool> _request() async {
    final granted = isWeb
        ? await _web?.requestNotificationsPermission()
        : await _android?.requestNotificationsPermission() ??
              await _ios?.requestPermissions(alert: true, sound: true);
    refreshSoon();
    return granted == true;
  }

  /// Asks for permission from Settings. A phone that no longer shows the
  /// question gets its notification settings opened instead.
  Future<bool> requestAccess() async {
    if (!_ready) return false;
    if (await _request()) return true;
    if (!isWeb) await _plugin.openAppNotificationSettings();
    return false;
  }

  /// Asks once, at the moment reminders first become useful. Browsers only
  /// allow this right after a tap.
  Future<void> askOnce() async {
    if (!_ready || await access() == NotificationAccess.granted) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('notificationsAsked') ?? false) return;
    await prefs.setBool('notificationsAsked', true);
    await _request();
  }
}

import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'routes/app_routes.dart';
import 'widgets/app_notice.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'services/account_service.dart';
import 'services/app_preferences.dart';
import 'services/notification_service.dart';
import 'services/resource_service.dart';
import 'config/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final query = Uri.base.queryParameters;
  AppRoutes.authReturn =
      query.containsKey('code') ||
      query.containsKey('error') ||
      Uri.base.fragment.contains('access_token=');
  GoRouter.optionURLReflectsImperativeAPIs = true;
  try {
    await (
      initializeDateFormatting('ur'),
      AppPreferences.instance.load(),
      SupabaseConfig.initialize(),
    ).wait;
  } catch (_) {
    runApp(const StartupErrorApp(onRetry: main));
    return;
  }
  Supabase.instance.client.auth.onAuthStateChange.listen(
    (state) {
      if (state.event == AuthChangeEvent.signedOut) {
        AccountService.clearSessionState();
        // Recheck protected routes even when another tab ended this session.
        AppRoutes.router.refresh();
      } else if (state.event == AuthChangeEvent.passwordRecovery) {
        AccountService.passwordRecovery = true;
        AppRoutes.router.go(AppRoutes.resetPassword);
      } else if (state.event == AuthChangeEvent.signedIn &&
          AppRoutes.router.routeInformationProvider.value.uri.path ==
              AppRoutes.login &&
          !AccountService.interactiveLogin) {
        AppRoutes.router.go(AppRoutes.authLanding);
      }
    },
    onError: (Object error) {
      final context =
          AppRoutes.router.routerDelegate.navigatorKey.currentContext;
      if (context != null && context.mounted) {
        showNotice(
          context,
          'Your sign-in link or session expired. Please sign in again.',
        );
      }
    },
  );
  runApp(const UniMateApp());
  final notifications = NotificationService.instance
    ..onOpen = AppRoutes.router.go
    ..onBanner = (reminders) {
      final context =
          AppRoutes.router.routerDelegate.navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      showNotice(
        context,
        [
          for (final reminder in reminders)
            '${reminder.title}\n${reminder.body}',
        ].join('\n\n'),
        success: true,
        icon: Icons.notifications_active_outlined,
      );
    };
  unawaited(notifications.start());
  if (!kIsWeb) {
    unawaited(ResourceService.clearDownloads());
    unawaited(_openPaymentLinks());
  }
}

/// Opens the plans when the student comes back from the payment page. In a
/// browser the address does that by itself.
Future<void> _openPaymentLinks() async {
  String? payment(Uri? link) =>
      link?.scheme == 'com.unimateai.app' && link?.host == 'payment'
      ? link!.pathSegments.firstOrNull ?? 'done'
      : null;
  final links = AppLinks();
  final first = await links.getInitialLink();
  AppRoutes.paymentReturn = payment(first);
  links.uriLinkStream.listen((link) {
    final outcome = payment(link);
    // The link that started the app waits until the start screen is done.
    if (outcome == null || (link == first && AppRoutes.paymentReturn != null)) {
      return;
    }
    AppRoutes.router.go('${AppRoutes.plans}?payment=$outcome');
  });
}

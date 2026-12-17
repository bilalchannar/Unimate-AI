import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router/app_router.dart';
import 'theme/app_theme.dart';

class UniMateApp extends ConsumerWidget {
  const UniMateApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'UniMate AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}

class UniMateTestApp extends StatelessWidget {
  const UniMateTestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const ProviderScope(child: UniMateApp());
  }
}

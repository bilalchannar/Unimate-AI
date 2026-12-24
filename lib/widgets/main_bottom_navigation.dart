import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_palette.dart';

import 'package:go_router/go_router.dart';

import '../routes/app_routes.dart';

class MainBottomNavigation extends StatelessWidget {
  const MainBottomNavigation({required this.selectedIndex, super.key});
  final int selectedIndex;

  static const _items = [
    (Icons.home_outlined, 'Home'),
    (Icons.menu_book_outlined, 'Courses'),
    (Icons.calendar_month_outlined, 'Planner'),
    (Icons.auto_awesome_outlined, 'AI Tutor'),
    (Icons.person_outline, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: AppPalette.of(context).divider)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final selected =
                  GoRouterState.of(context).uri.path ==
                  [
                    AppRoutes.dashboard,
                    AppRoutes.courses,
                    AppRoutes.planner,
                    AppRoutes.aiTutor,
                    AppRoutes.profile,
                  ][index];
              return Expanded(
                child: Semantics(
                  selected: selected,
                  button: true,
                  child: InkWell(
                    onTap: () => _navigate(context, index),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.$1,
                          color: selected
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                          size: 21,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr(item.$2),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: selected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                            fontSize: 10,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    switch (index) {
      case 0:
        context.go(AppRoutes.dashboard);
      case 1:
        context.go(AppRoutes.courses);
      case 2:
        context.go(AppRoutes.planner);
      case 3:
        context.go(AppRoutes.aiTutor);
      case 4:
        context.go(AppRoutes.profile);
    }
  }
}

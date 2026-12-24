import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/tr.dart';
import '../routes/app_routes.dart';
import '../theme/app_palette.dart';

class AuthTabs extends StatelessWidget {
  const AuthTabs({required this.selectedSignIn, super.key});

  final bool selectedSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.of(context).muted,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _buildTab(context, tr('Sign in'), selectedSignIn, AppRoutes.login),
          _buildTab(context, tr('Sign up'), !selectedSignIn, AppRoutes.signup),
        ],
      ),
    );
  }

  Widget _buildTab(
    BuildContext context,
    String label,
    bool selected,
    String route,
  ) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () {
          if (!selected) context.go(route);
        },
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppPalette.of(context).surface
                : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 5,
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? AppPalette.of(context).primary
                  : AppPalette.of(context).secondaryText,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

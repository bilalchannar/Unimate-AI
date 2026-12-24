import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_palette.dart';
import 'icon_badge.dart';

/// Shown where a list has nothing in it yet.
class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({
    required this.icon,
    required this.message,
    this.action,
    super.key,
  }) : onRetry = null;

  /// For a list that could not be loaded.
  const EmptyStateWidget.failed({
    required this.message,
    this.onRetry,
    super.key,
  }) : icon = Icons.cloud_off_outlined,
       action = null;

  final IconData icon;
  final String message;
  final Widget? action;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final action = onRetry == null
        ? this.action
        : OutlinedButton(onPressed: onRetry, child: Text(tr('Try again')));
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconBadge(icon, size: 54),
          const SizedBox(height: 13),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.secondaryText,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 14), action],
        ],
      ),
    );
  }
}

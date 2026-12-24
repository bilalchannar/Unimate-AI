import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import 'custom_button.dart';

/// The app's popup for forms, pickers and details: a coloured header, a body
/// that scrolls when it does not fit, and buttons that always stay in view.
class AppDialog extends StatelessWidget {
  const AppDialog({
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 4),
    this.cancel,
    this.action,
    this.onAction,
    this.busy = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final EdgeInsets padding;

  /// The button that closes the popup, "Cancel" unless given.
  final String? cancel;

  /// The main button. Without it the popup can only be closed.
  final String? action;
  final VoidCallback? onAction;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);
    return Dialog(
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(icon: icon, title: title, subtitle: subtitle),
            Flexible(
              child: SingleChildScrollView(
                padding: padding,
                child: Theme(
                  data: theme.copyWith(
                    inputDecorationTheme: theme.inputDecorationTheme.copyWith(
                      fillColor: palette.background,
                    ),
                  ),
                  child: child,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: _DialogButtons(
                cancel: cancel,
                action: action,
                onAction: onAction,
                busy: busy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.icon, required this.title, this.subtitle});

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(gradient: AppColors.headerGradient),
    child: Stack(
      children: [
        const PositionedDirectional(top: -46, end: -26, child: _Bubble(110)),
        const PositionedDirectional(bottom: -34, end: 62, child: _Bubble(64)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .28),
                  ),
                ),
                child: Icon(icon, color: Colors.white, size: 23),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      namesRoute: true,
                      container: true,
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: Color(0xFFE4E2FF),
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.size);
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: .08),
    ),
  );
}

class _DialogButtons extends StatelessWidget {
  const _DialogButtons({
    this.cancel,
    this.action,
    this.onAction,
    this.busy = false,
    this.isDanger = false,
  });

  final String? cancel;
  final String? action;
  final VoidCallback? onAction;
  final bool busy;
  final bool isDanger;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: CustomButton(
          label: cancel ?? tr('Cancel'),
          height: 48,
          isOutlined: true,
          onPressed: () => Navigator.pop(context),
        ),
      ),
      if (action != null) ...[
        const SizedBox(width: 10),
        Expanded(
          child: CustomButton(
            label: action!,
            height: 48,
            isDanger: isDanger,
            isLoading: busy,
            onPressed: onAction,
          ),
        ),
      ],
    ],
  );
}

/// A short question with a large icon above it.
///
/// Closing it, or its cancel button, answers with null.
class QuestionDialog extends StatelessWidget {
  const QuestionDialog({
    required this.icon,
    required this.title,
    required this.message,
    required this.buttons,
    this.isDanger = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget buttons;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = isDanger ? palette.error : palette.primary;
    return Dialog(
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 360),
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 76,
                height: 76,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: .09),
                ),
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: .16),
                  ),
                  child: Icon(icon, color: color, size: 27),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                namesRoute: true,
                container: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: palette.secondaryText,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              buttons,
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks the student before doing something. True only when they agree.
Future<bool> confirmAction(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  required String action,
  String? cancel,
  bool isDanger = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => QuestionDialog(
        icon: icon,
        title: title,
        message: message,
        isDanger: isDanger,
        buttons: _DialogButtons(
          cancel: cancel,
          action: action,
          isDanger: isDanger,
          onAction: () => Navigator.pop(context, true),
        ),
      ),
    ) ??
    false;

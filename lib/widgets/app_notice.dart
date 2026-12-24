import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/tr.dart';
import '../theme/app_palette.dart';
import 'icon_badge.dart';

/// Shows [message] in the student's language at the top of the screen.
void showNotice(
  BuildContext context,
  String message, {
  bool success = false,
  IconData? icon,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final safe =
      RegExp(
        r'Exception|Postgrest|stack trace|https?://|DioError',
        caseSensitive: false,
      ).hasMatch(message)
      ? 'Could not complete this action. Check your connection and try again.'
      : message;

  messenger.removeCurrentMaterialBanner();
  messenger.showMaterialBanner(
    MaterialBanner(
      // The banner itself is invisible. Its content is a card on the screen.
      backgroundColor: Colors.transparent,
      dividerColor: Colors.transparent,
      elevation: 0,
      minActionBarHeight: 0,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 0, 2),
      content: _TimedNotice(
        key: UniqueKey(),
        // A reminder needs more time to read than a confirmation.
        seconds: icon != null
            ? 12
            : success
            ? 3
            : 5,
        child: _NoticeCard(
          text: tr(safe),
          icon:
              icon ??
              (success ? Icons.check_circle_outline : Icons.error_outline),
          kind: icon != null
              ? _Kind.reminder
              : success
              ? _Kind.success
              : _Kind.error,
          onClose: messenger.hideCurrentMaterialBanner,
        ),
      ),
      actions: const [SizedBox.shrink()],
    ),
  );
}

enum _Kind { reminder, success, error }

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.text,
    required this.icon,
    required this.kind,
    required this.onClose,
  });

  final String text;
  final IconData icon;
  final _Kind kind;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final (color, background, border) = switch (kind) {
      _Kind.reminder => (palette.primary, palette.tint, palette.tintBorder),
      _Kind.success => (
        palette.success,
        palette.pick(0xFFF0FDF4, 0xFF10291F),
        palette.pick(0xFFBBF7D0, 0xFF1F5E41),
      ),
      _Kind.error => (
        palette.error,
        palette.pick(0xFFFEF2F2, 0xFF2D1720),
        palette.pick(0xFFFECACA, 0xFF7F2A33),
      ),
    };
    return Center(
      heightFactor: 1,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 608),
        padding: const EdgeInsetsDirectional.fromSTEB(11, 9, 3, 9),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            IconBadge(icon, color: color, size: 36),
            const SizedBox(width: 11),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  text,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    height: 1.4,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: tr('Dismiss notice'),
              onPressed: onClose,
              icon: Icon(Icons.close, color: palette.secondaryText, size: 19),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimedNotice extends StatefulWidget {
  _TimedNotice({super.key, required int seconds, required this.child})
    : end = DateTime.now().add(Duration(seconds: seconds));

  /// A new screen shows the same notice again, so it keeps its first end time.
  final DateTime end;
  final Widget child;
  @override
  State<_TimedNotice> createState() => _TimedNoticeState();
}

class _TimedNoticeState extends State<_TimedNotice> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer(widget.end.difference(DateTime.now()), () {
      if (mounted) ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/tr.dart';

/// Shows [message] in the student's language at the top of the screen.
void showNotice(
  BuildContext context,
  String message, {
  bool success = false,
  IconData? icon,
}) {
  final messenger = ScaffoldMessenger.of(context);
  final color = success ? const Color(0xff087649) : const Color(0xffb42337);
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
      backgroundColor: color,
      leading: Icon(
        icon ?? (success ? Icons.check_circle_outline : Icons.error_outline),
        color: Colors.white,
      ),
      content: _TimedNotice(
        key: UniqueKey(),
        // A reminder needs more time to read than a confirmation.
        seconds: icon != null
            ? 12
            : success
            ? 3
            : 5,
        child: Semantics(
          liveRegion: true,
          child: Text(tr(safe), style: const TextStyle(color: Colors.white)),
        ),
      ),
      actions: [
        IconButton(
          tooltip: tr('Dismiss notice'),
          onPressed: () => messenger.hideCurrentMaterialBanner(),
          icon: const Icon(Icons.close, color: Colors.white),
        ),
      ],
    ),
  );
}

class _TimedNotice extends StatefulWidget {
  const _TimedNotice({super.key, required this.seconds, required this.child});
  final int seconds;
  final Widget child;
  @override
  State<_TimedNotice> createState() => _TimedNoticeState();
}

class _TimedNoticeState extends State<_TimedNotice> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer(Duration(seconds: widget.seconds), () {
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

import 'package:flutter/material.dart';

/// Disposes [controllers] once the dialog around [child] has left the screen.
///
/// `showDialog` completes while the dialog is still animating out, so disposing
/// straight after it breaks the text fields that are still visible.
class ControllerScope extends StatefulWidget {
  const ControllerScope({
    required this.controllers,
    required this.child,
    super.key,
  });
  final List<TextEditingController> controllers;
  final Widget child;

  @override
  State<ControllerScope> createState() => _ControllerScopeState();
}

class _ControllerScopeState extends State<ControllerScope> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

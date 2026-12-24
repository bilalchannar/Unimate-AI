import 'package:flutter/material.dart';

/// Small text with an icon beside it.
///
/// Use this instead of typing symbols such as "●" or "→" into the text: those
/// need an extra font that the web app downloads late, and show as empty boxes
/// until it arrives.
class IconLabel extends StatelessWidget {
  const IconLabel(
    this.text, {
    required this.icon,
    required this.style,
    this.iconColor,
    this.iconSize = 12,
    this.iconAfter = false,
    super.key,
  });

  /// A coloured status dot in front of [text].
  const IconLabel.dot(
    this.text, {
    required this.style,
    this.iconColor,
    super.key,
  }) : icon = Icons.circle,
       iconSize = 8,
       iconAfter = false;

  final String text;
  final IconData icon;
  final TextStyle style;
  final Color? iconColor;
  final double iconSize;
  final bool iconAfter;

  @override
  Widget build(BuildContext context) {
    final children = [
      Icon(icon, size: iconSize, color: iconColor ?? style.color),
      const SizedBox(width: 4),
      Flexible(child: Text(text, style: style)),
    ];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: iconAfter ? children.reversed.toList() : children,
    );
  }
}

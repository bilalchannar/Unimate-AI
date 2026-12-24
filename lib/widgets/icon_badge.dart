import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// An icon on a soft square of its own colour.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {this.color, this.size = 42, super.key});

  final IconData icon;

  /// The app's main colour unless given.
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = this.color ?? palette.primary;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: palette.isDark ? .18 : .1),
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: Icon(icon, color: color, size: size * .5),
    );
  }
}

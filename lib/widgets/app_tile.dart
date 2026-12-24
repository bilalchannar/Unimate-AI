import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'icon_badge.dart';
import 'name_text.dart';

/// One choice in a popup, or one item in a list.
class AppTile extends StatelessWidget {
  const AppTile({
    required this.title,
    this.icon,
    this.subtitle,
    this.color,
    this.trailing,
    this.selected = false,
    this.isName = false,
    this.onTap,
    super.key,
  });

  final String title;
  final IconData? icon;
  final String? subtitle;

  /// Colours the icon. A red one also colours the title.
  final Color? color;

  /// An arrow unless given, for a tile that opens something.
  final Widget? trailing;
  final bool selected;

  /// Whether the student wrote [title], so it reads in its own direction.
  final bool isName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final style = TextStyle(
      color: color == palette.error ? color : palette.text,
      fontSize: 14,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? palette.tint : palette.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: selected ? palette.primary : palette.border),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Row(
              children: [
                if (icon != null) ...[
                  IconBadge(icon!, color: color),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      isName
                          ? NameText(title, maxLines: 2, style: style)
                          : Text(title, style: style),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: palette.secondaryText,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: palette.primary)
                else if (trailing != null)
                  trailing!
                else if (onTap != null)
                  Icon(Icons.chevron_right, color: palette.hint, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

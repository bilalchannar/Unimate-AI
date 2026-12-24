import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Surface, line and text colours for the light or dark theme in use.
///
/// Buttons that carry white text keep [AppColors.primary] in both themes.
class AppPalette {
  const AppPalette._({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.text,
    required this.secondaryText,
    required this.hint,
    required this.primary,
    required this.secondary,
    required this.border,
    required this.divider,
    required this.track,
    required this.muted,
    required this.tint,
    required this.tintBorder,
    required this.success,
    required this.error,
  });

  static const _light = AppPalette._(
    isDark: false,
    background: AppColors.background,
    surface: AppColors.surface,
    text: AppColors.primaryText,
    secondaryText: AppColors.secondaryText,
    hint: Color(0xFF94A3B8),
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    border: Color(0xFFDCE4F0),
    divider: Color(0xFFE2E8F0),
    track: Color(0xFFEAF0F6),
    muted: Color(0xFFF1F5F9),
    tint: Color(0xFFEEF2FF),
    tintBorder: Color(0xFFDDE3FF),
    success: AppColors.success,
    error: AppColors.error,
  );

  static const _dark = AppPalette._(
    isDark: true,
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    text: AppColors.darkText,
    secondaryText: Color(0xFFB6C2D9),
    hint: Color(0xFF8593AD),
    primary: AppColors.darkPrimary,
    secondary: AppColors.darkSecondary,
    border: Color(0xFF2C3654),
    divider: Color(0xFF2C3654),
    track: Color(0xFF2C3654),
    muted: Color(0xFF1E2742),
    tint: Color(0xFF1F2747),
    tintBorder: Color(0xFF3A4680),
    success: Color(0xFF4ADE80),
    error: Color(0xFFF87171),
  );

  static AppPalette of(BuildContext context) =>
      forBrightness(Theme.of(context).brightness);

  static AppPalette forBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? _dark : _light;

  final bool isDark;
  final Color background;
  final Color surface;
  final Color text;
  final Color secondaryText;
  final Color hint;
  final Color primary;
  final Color secondary;
  final Color border;
  final Color divider;
  final Color track;
  final Color muted;
  final Color tint;
  final Color tintBorder;
  final Color success;
  final Color error;

  /// A colour used in one place only, with its dark counterpart.
  Color pick(int light, int dark) => Color(isDark ? dark : light);
}

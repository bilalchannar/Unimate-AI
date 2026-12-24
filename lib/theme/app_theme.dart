import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_palette.dart';

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final palette = AppPalette.forBrightness(brightness);
    final colors = ColorScheme.fromSeed(
      seedColor: palette.primary,
      brightness: brightness,
      primary: palette.primary,
      primaryContainer: palette.tint,
      onPrimaryContainer: palette.primary,
      secondary: palette.secondary,
      surface: palette.surface,
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: palette.surface,
      surfaceContainerLow: palette.surface,
      surfaceContainer: palette.muted,
      surfaceContainerHigh: palette.muted,
      surfaceContainerHighest: palette.track,
      onSurface: palette.text,
      onSurfaceVariant: palette.secondaryText,
      outline: palette.hint,
      outlineVariant: palette.border,
      error: palette.error,
    );
    final base = Typography.material2021().black.apply(
      bodyColor: palette.text,
      displayColor: palette.text,
      fontFamily: 'Inter',
    );
    // What the student types in a field.
    final text = base.copyWith(
      bodyLarge: base.bodyLarge?.copyWith(fontSize: 14.5, letterSpacing: .1),
    );
    const strong = TextStyle(fontWeight: FontWeight.w600);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );

    /// [on] while selected, otherwise [off].
    WidgetStateProperty<Color?> selected(Color? on, Color? off) =>
        WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? on : off,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: palette.background,
      // Dropdown menus take their background from here.
      canvasColor: palette.surface,
      focusColor: palette.tint,
      hoverColor: palette.primary.withValues(alpha: .04),
      textTheme: text,
      dividerTheme: DividerThemeData(color: palette.divider),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        barrierColor: const Color(0x8C0B1020),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        clipBehavior: Clip.antiAlias,
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 420),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: palette.isDark
              ? BorderSide(color: palette.border)
              : BorderSide.none,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBarrierColor: const Color(0x8C0B1020),
        showDragHandle: true,
        dragHandleColor: palette.pick(0xFFCBD5E1, 0xFF46527A),
        dragHandleSize: const Size(40, 4),
        clipBehavior: Clip.antiAlias,
        constraints: const BoxConstraints(maxWidth: 560),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: palette.surface,
        elevation: 6,
        shadowColor: Colors.black.withValues(alpha: .25),
        position: PopupMenuPosition.under,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),
        hintStyle: TextStyle(color: palette.hint, fontSize: 14.5),
        labelStyle: TextStyle(color: palette.secondaryText, fontSize: 14.5),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.error)
                ? palette.error
                : states.contains(WidgetState.focused)
                ? palette.primary
                : palette.secondaryText,
            fontWeight: FontWeight.w600,
          ),
        ),
        prefixIconColor: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? palette.primary
              : palette.hint,
        ),
        suffixIconColor: palette.secondaryText,
        border: WidgetStateInputBorder.resolveWith((states) {
          final focused = states.contains(WidgetState.focused);
          final color = states.contains(WidgetState.error)
              ? palette.error
              : focused
              ? palette.primary
              : palette.border;
          return OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: color, width: focused ? 1.6 : 1),
          );
        }),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: buttonShape,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // White text needs this shade in both themes.
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 48),
          textStyle: strong,
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.primary,
          backgroundColor: palette.surface,
          side: BorderSide(color: palette.border),
          minimumSize: const Size(48, 44),
          textStyle: strong,
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.primary,
          textStyle: strong,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 46)),
          backgroundColor: selected(AppColors.primary, palette.background),
          foregroundColor: selected(Colors.white, palette.secondaryText),
          iconColor: selected(Colors.white, palette.secondaryText),
          side: WidgetStatePropertyAll(BorderSide(color: palette.border)),
          textStyle: const WidgetStatePropertyAll(strong),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: selected(Colors.white, palette.hint),
        trackColor: selected(AppColors.primary, palette.track),
        trackOutlineColor: selected(Colors.transparent, palette.border),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: selected(AppColors.primary, null),
        checkColor: const WidgetStatePropertyAll(Colors.white),
        side: BorderSide(color: palette.hint, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        inactiveTrackColor: palette.track,
        tickMarkShape: SliderTickMarkShape.noTickMark,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: palette.primary,
        collapsedIconColor: palette.secondaryText,
        shape: const Border(),
        collapsedShape: const Border(),
      ),
      tooltipTheme: TooltipThemeData(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12),
        decoration: BoxDecoration(
          color: palette.pick(0xFF1E1B4B, 0xFF3A4680),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        weekdayStyle: TextStyle(
          color: palette.hint,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        dayStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
        dayShape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        dayForegroundColor: _dayText(palette, palette.text),
        dayBackgroundColor: selected(AppColors.primary, null),
        todayForegroundColor: _dayText(palette, palette.primary),
        todayBackgroundColor: selected(AppColors.primary, palette.tint),
        todayBorder: BorderSide(color: palette.tintBorder),
        yearForegroundColor: _dayText(palette, palette.text),
        yearBackgroundColor: selected(AppColors.primary, null),
        subHeaderForegroundColor: palette.text,
        toggleButtonTextStyle: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  static WidgetStateProperty<Color?> _dayText(AppPalette palette, Color open) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.white
            : states.contains(WidgetState.disabled)
            ? palette.hint.withValues(alpha: .5)
            : open,
      );
}

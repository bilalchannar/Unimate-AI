import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF4338CA);
  static const secondary = Color(0xFF7C3AED);
  static const accent = Color(0xFF06B6D4);
  static const background = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const primaryText = Color(0xFF0F172A);
  static const secondaryText = Color(0xFF475569);
  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFDC2626);

  static const darkBackground = Color(0xFF0B1020);
  static const darkSurface = Color(0xFF151C32);
  static const darkPrimary = Color(0xFF818CF8);
  static const darkSecondary = Color(0xFFA78BFA);
  static const darkAccent = Color(0xFF22D3EE);
  static const darkText = Color(0xFFF8FAFC);

  static const signatureGradient = LinearGradient(
    colors: [primary, secondary, accent],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Behind white text, which would be hard to read on the light blue end of
  /// [signatureGradient].
  static const headerGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const dangerGradient = LinearGradient(
    colors: [Color(0xFFB91C1C), error],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

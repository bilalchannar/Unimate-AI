import 'package:flutter/material.dart';

abstract final class AppTextStyles {
  static const String fontFamily = 'Inter';

  static TextStyle get heading => const TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
  );

  static TextStyle get body =>
      const TextStyle(fontFamily: fontFamily, fontSize: 16);
}

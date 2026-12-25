import 'package:flutter/material.dart';

abstract final class AppColors {
  static const Color bg = Color(0xFF080B10);
  static const Color surface = Color(0xFF121A23);
  static const Color surfaceAlt = Color(0xFF17222D);
  static const Color stroke = Color(0xFF22303F);
  static const Color accent = Color(0xFF2DD4BF);
  static const Color accent2 = Color(0xFF38BDF8);
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color danger = Color(0xFFF87171);
  static const Color amber = Color(0xFFFBBF24);
}

ThemeData buildTheme() {
  final ThemeData base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    // ملاحظة: fontFamily مش موجود في copyWith — بيتحدد في textTheme تحت.
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.accent,
      secondary: AppColors.accent2,
      surface: AppColors.surface,
      error: AppColors.danger,
      onPrimary: const Color(0xFF04231F),
      onSurface: AppColors.textPrimary,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Cairo',
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: AppColors.textPrimary,
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.surfaceAlt,
      contentTextStyle: TextStyle(fontFamily: 'Cairo', color: AppColors.textPrimary, fontSize: 13),
    ),
    dividerColor: AppColors.stroke,
  );
}

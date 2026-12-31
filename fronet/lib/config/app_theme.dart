import 'package:flutter/material.dart';

class AppColors {
  static const terracotta = Color(0xFFB5533C);
  static const cream = Color(0xFFF4EBDD);
  static const charcoal = Color(0xFF2E2A27);
}

class AppTheme {
  static final light = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.terracotta,
      primary: AppColors.terracotta,
      secondary: AppColors.charcoal,
      surface: AppColors.cream,
    ),
    scaffoldBackgroundColor: AppColors.cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.terracotta,
      foregroundColor: AppColors.cream,
    ),
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: AppColors.charcoal,
      displayColor: AppColors.charcoal,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.terracotta,
        foregroundColor: AppColors.cream,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: AppColors.terracotta, width: 2),
      ),
      prefixIconColor: AppColors.terracotta,
    ),
  );
}

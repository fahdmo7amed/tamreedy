import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData build() {
    const ColorScheme scheme = ColorScheme.light(
      primary: AppColors.navy,
      onPrimary: AppColors.white,
      secondary: AppColors.gold,
      onSecondary: AppColors.navyDeep,
      surface: AppColors.white,
      onSurface: AppColors.ink,
      error: AppColors.red,
      onError: AppColors.white,
    );

    final TextTheme base = ThemeData.light().textTheme;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Cairo',
      scaffoldBackgroundColor: AppColors.cream,
      textTheme: base
          .apply(fontFamily: 'Cairo', bodyColor: AppColors.ink, displayColor: AppColors.ink)
          .copyWith(
            displaySmall: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 30,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              height: 1.35,
            ),
            headlineMedium: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
              height: 1.4,
            ),
            titleLarge: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
            titleMedium: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
            bodyLarge: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              height: 1.6,
              color: AppColors.ink,
            ),
            bodyMedium: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 13.5,
              height: 1.6,
              color: AppColors.ink,
            ),
            bodySmall: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 12,
              height: 1.5,
              color: AppColors.muted,
            ),
            labelLarge: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.white,
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: const TextStyle(fontFamily: 'Cairo', color: AppColors.muted, fontSize: 13.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.6),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.navy,
        contentTextStyle: TextStyle(fontFamily: 'Cairo', color: AppColors.white, fontSize: 13.5),
        behavior: SnackBarBehavior.floating,
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.goldSoft,
        elevation: 8,
        labelTextStyle: WidgetStatePropertyAll<TextStyle>(
          TextStyle(fontFamily: 'Cairo', fontSize: 11.5, fontWeight: FontWeight.w600),
        ),
        iconTheme: WidgetStatePropertyAll<IconThemeData>(IconThemeData(size: 22)),
      ),
    );
  }
}

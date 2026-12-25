import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF176B45);
  static const secondary = Color(0xFF83C995);
  static const background = Color(0xFFF3F8F3);
  static const textDark = Color(0xFF12301F);
  static const textGray = Color(0xFF5F6F66);

  // Dark surfaces. The brand green stays the same so the app still looks like itself.
  static const darkBackground = Color(0xFF101613);
  static const darkSurface = Color(0xFF1A2320);
  static const darkText = Color(0xFFE8F1EB);
  static const darkTextGray = Color(0xFF9FB0A6);
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      surface: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'NotoSans',
      fontFamilyFallback: const ['NotoNaskh'],
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontWeight: FontWeight.w700, color: AppColors.textDark),
        titleMedium: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark),
        bodyMedium: TextStyle(color: AppColors.textDark, height: 1.5),
        bodySmall: TextStyle(color: AppColors.textGray),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.secondary.withOpacity(0.45),
      ),
    );
  }

  /// Same shapes and type as the light theme, on dark surfaces. Text colours come
  /// from the colour scheme, so a screen that uses theme colours follows along;
  /// the few places that hard-code a dark ink colour keep doing so on purpose.
  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      primary: AppColors.secondary,
      secondary: AppColors.primary,
      surface: AppColors.darkSurface,
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'NotoSans',
      fontFamilyFallback: const ['NotoNaskh'],
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.darkBackground,
        foregroundColor: AppColors.darkText,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontWeight: FontWeight.w700, color: AppColors.darkText),
        titleMedium: TextStyle(fontWeight: FontWeight.w600, color: AppColors.darkText),
        bodyMedium: TextStyle(color: AppColors.darkText, height: 1.5),
        bodySmall: TextStyle(color: AppColors.darkTextGray),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        indicatorColor: AppColors.secondary.withOpacity(0.35),
      ),
      listTileTheme: const ListTileThemeData(iconColor: AppColors.darkTextGray),
    );
  }
}

import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';

class AppTheme {
  static ThemeData resolve({
    required AppThemeStyle style,
    required UiFontFamily fontFamily,
    required Brightness platformBrightness,
  }) {
    final resolvedStyle = style == AppThemeStyle.system
        ? (platformBrightness == Brightness.dark
            ? AppThemeStyle.dark
            : AppThemeStyle.light)
        : style;

    final baseTheme = switch (resolvedStyle) {
      AppThemeStyle.light => lightTheme,
      AppThemeStyle.gray => grayTheme,
      AppThemeStyle.dark => darkTheme,
      AppThemeStyle.system => lightTheme,
    };

    final family = _fontFamily(fontFamily);
    if (family == null) {
      return baseTheme;
    }
    final themedText = baseTheme.textTheme.apply(fontFamily: family);
    return baseTheme.copyWith(
      textTheme: themedText,
      primaryTextTheme: baseTheme.primaryTextTheme.apply(fontFamily: family),
    );
  }

  static ThemeData get lightTheme {
    const seed = Color(0xFF2B6CB0);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xFFF4F7FB),
      appBarTheme: const AppBarTheme(
        foregroundColor: Color(0xFF10243A),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FBFE),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
      ),
    );
  }

  static ThemeData get grayTheme {
    const surface = Color(0xFFE3E5E8);
    const seed = Color(0xFF6B7280);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.light,
      ).copyWith(
        surface: surface,
        surfaceContainerLowest: const Color(0xFFF0F1F3),
        surfaceContainerLow: const Color(0xFFE8EAED),
        surfaceContainer: const Color(0xFFDFE2E6),
        surfaceContainerHigh: const Color(0xFFD4D8DD),
        surfaceContainerHighest: const Color(0xFFC9CED4),
      ),
      scaffoldBackgroundColor: const Color(0xFFD9DDE2),
      appBarTheme: const AppBarTheme(
        foregroundColor: Color(0xFF20262D),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF0F1F3),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFFF0F1F3),
        elevation: 0,
      ),
    );
  }

  static ThemeData get darkTheme {
    const seed = Color(0xFF7FB0DE);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF0E1720),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF182331),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFF101B27),
        elevation: 0,
      ),
    );
  }

  static String? _fontFamily(UiFontFamily fontFamily) {
    return switch (fontFamily) {
      UiFontFamily.system => null,
      UiFontFamily.modern => 'Helvetica Neue',
      UiFontFamily.japanese => 'Hiragino Sans',
      UiFontFamily.serif => 'Times New Roman',
      UiFontFamily.monospace => 'Menlo',
    };
  }
}

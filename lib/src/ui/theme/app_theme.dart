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

  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        seed: const Color(0xFF6A8CA8),
        scaffold: const Color(0xFFF2F4F6),
        surface: const Color(0xFFFCFCFD),
        lowSurface: const Color(0xFFF5F7F8),
        highSurface: const Color(0xFFE8ECEF),
      );

  static ThemeData get grayTheme => _buildTheme(
        brightness: Brightness.light,
        seed: const Color(0xFF7B828B),
        scaffold: const Color(0xFFE4E7EA),
        surface: const Color(0xFFF5F6F7),
        lowSurface: const Color(0xFFEFF1F3),
        highSurface: const Color(0xFFDCE0E4),
      );

  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        seed: const Color(0xFF8CA6BC),
        scaffold: const Color(0xFF171B20),
        surface: const Color(0xFF1D232A),
        lowSurface: const Color(0xFF242B33),
        highSurface: const Color(0xFF303844),
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color seed,
    required Color scaffold,
    required Color surface,
    required Color lowSurface,
    required Color highSurface,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    ).copyWith(
      surface: surface,
      surfaceContainerLowest: scaffold,
      surfaceContainerLow: lowSurface,
      surfaceContainer: lowSurface,
      surfaceContainerHigh: Color.lerp(lowSurface, highSurface, 0.55)!,
      surfaceContainerHighest: highSurface,
      outlineVariant: brightness == Brightness.dark
          ? const Color(0xFF3A434F)
          : const Color(0xFFD5DADF),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      appBarTheme: AppBarTheme(
        foregroundColor: scheme.onSurface,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Color.lerp(surface, lowSurface, 0.32)?.withValues(
          alpha: brightness == Brightness.dark ? 0.95 : 0.93,
        ),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Color.lerp(lowSurface, surface, 0.38)?.withValues(
          alpha: 0.94,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Color.lerp(lowSurface, surface, 0.28)?.withValues(
          alpha: 0.92,
        ),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.42)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.65),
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

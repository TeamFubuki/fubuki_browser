import 'package:flutter/material.dart';

import '../../core/models/app_settings.dart';

class AppTheme {
  static const double controlRadius = 16;
  static const double compactRadius = 12;
  static const double panelRadius = 24;
  static const double pillRadius = 999;

  static final Map<_ThemeCacheKey, ThemeData> _cache = {};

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

    final key = _ThemeCacheKey(resolvedStyle, fontFamily, platformBrightness);
    return _cache.putIfAbsent(key, () => _buildThemeData(key));
  }

  static ThemeData _buildThemeData(_ThemeCacheKey key) {
    final baseTheme = switch (key.style) {
      AppThemeStyle.light => lightTheme,
      AppThemeStyle.gray => grayTheme,
      AppThemeStyle.dark => darkTheme,
      AppThemeStyle.system => lightTheme,
    };

    final family = _fontFamily(key.fontFamily);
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
        seed: const Color(0xFF4E6477),
        scaffold: const Color(0xFFEFF2F4),
        surface: const Color(0xFFF9FBFC),
        lowSurface: const Color(0xFFF1F4F6),
        highSurface: const Color(0xFFE1E7EB),
      );

  static ThemeData get grayTheme => _buildTheme(
        brightness: Brightness.light,
        seed: const Color(0xFF707781),
        scaffold: const Color(0xFFE5E8EB),
        surface: const Color(0xFFF3F5F6),
        lowSurface: const Color(0xFFECEFF1),
        highSurface: const Color(0xFFD8DDE1),
      );

  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        seed: const Color(0xFF8A9AA8),
        scaffold: const Color(0xFF15191E),
        surface: const Color(0xFF1D2328),
        lowSurface: const Color(0xFF242B31),
        highSurface: const Color(0xFF313A43),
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
          alpha: brightness == Brightness.dark ? 0.9 : 0.84,
        ),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(panelRadius),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Color.lerp(lowSurface, surface, 0.38)?.withValues(
          alpha: 0.94,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(controlRadius),
          borderSide: BorderSide(color: scheme.primary, width: 1.4),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(controlRadius),
            ),
          ),
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(controlRadius),
            ),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(controlRadius),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Color.lerp(lowSurface, surface, 0.28)?.withValues(
          alpha: 0.92,
        ),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.42)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(pillRadius),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(panelRadius),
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

class _ThemeCacheKey {
  const _ThemeCacheKey(this.style, this.fontFamily, this.platformBrightness);

  final AppThemeStyle style;
  final UiFontFamily fontFamily;
  final Brightness platformBrightness;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _ThemeCacheKey &&
          style == other.style &&
          fontFamily == other.fontFamily &&
          platformBrightness == other.platformBrightness;

  @override
  int get hashCode => Object.hash(style, fontFamily, platformBrightness);
}

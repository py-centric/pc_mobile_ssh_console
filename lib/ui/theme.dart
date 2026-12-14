import 'package:flutter/material.dart';

enum PycThemeMode { dark, light, highContrast }

extension PycThemeModeMeta on PycThemeMode {
  String get label {
    switch (this) {
      case PycThemeMode.dark:
        return 'Obsidian Dark';
      case PycThemeMode.light:
        return 'Daylight Ivory';
      case PycThemeMode.highContrast:
        return 'High Contrast AAA';
    }
  }
}

class PycPalette {
  const PycPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.terminalBg,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.primary,
    required this.primarySoft,
    required this.onPrimary,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.borderWidth,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color terminalBg;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color primary;
  final Color primarySoft;
  final Color onPrimary;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final double borderWidth;

  static PycPalette of(PycThemeMode mode) {
    switch (mode) {
      case PycThemeMode.dark:
        return const PycPalette(
          canvas: Color(0xFF0B0F19),
          surface: Color(0xFF111726),
          surfaceElevated: Color(0xFF172033),
          terminalBg: Color(0xFF070A12),
          border: Color(0xFF1F293D),
          borderStrong: Color(0xFF334155),
          textPrimary: Color(0xFFF1F5F9),
          textSecondary: Color(0xFFCBD5E1),
          textMuted: Color(0xFF94A3B8),
          primary: Color(0xFF7C3AED),
          primarySoft: Color(0x297C3AED),
          onPrimary: Color(0xFFFFFFFF),
          success: Color(0xFF10B981),
          warning: Color(0xFFF59E0B),
          danger: Color(0xFFEF4444),
          info: Color(0xFF38BDF8),
          borderWidth: 1.0,
        );
      case PycThemeMode.light:
        return const PycPalette(
          canvas: Color(0xFFF8F7FC),
          surface: Color(0xFFFFFFFF),
          surfaceElevated: Color(0xFFF1EFF9),
          terminalBg: Color(0xFF0B0F19),
          border: Color(0xFFE2DFF0),
          borderStrong: Color(0xFFC4B5FD),
          textPrimary: Color(0xFF0F172A),
          textSecondary: Color(0xFF334155),
          textMuted: Color(0xFF475569),
          primary: Color(0xFF5B21B6),
          primarySoft: Color(0x1A5B21B6),
          onPrimary: Color(0xFFFFFFFF),
          success: Color(0xFF047857),
          warning: Color(0xFFB45309),
          danger: Color(0xFFB91C1C),
          info: Color(0xFF0369A1),
          borderWidth: 1.0,
        );
      case PycThemeMode.highContrast:
        return const PycPalette(
          canvas: Color(0xFF000000),
          surface: Color(0xFF09090B),
          surfaceElevated: Color(0xFF18181B),
          terminalBg: Color(0xFF000000),
          border: Color(0xFFFFFFFF),
          borderStrong: Color(0xFFFFD54F),
          textPrimary: Color(0xFFFFFFFF),
          textSecondary: Color(0xFFF4F4F5),
          textMuted: Color(0xFFD4D4D8),
          primary: Color(0xFFC4B5FD),
          primarySoft: Color(0x33C4B5FD),
          onPrimary: Color(0xFF000000),
          success: Color(0xFF34D399),
          warning: Color(0xFFFFD54F),
          danger: Color(0xFFFCA5A5),
          info: Color(0xFF7DD3FC),
          borderWidth: 2.0,
        );
    }
  }
}

const List<FontFeature> kTabularNums = <FontFeature>[
  FontFeature.tabularFigures(),
];

ThemeData buildPycTheme(PycThemeMode mode) {
  final p = PycPalette.of(mode);
  final brightness =
      mode == PycThemeMode.light ? Brightness.light : Brightness.dark;
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'PycSans',
    brightness: brightness,
    scaffoldBackgroundColor: p.canvas,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      secondary: p.info,
      onSecondary: p.onPrimary,
      error: p.danger,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.textPrimary,
    ),
    dividerColor: p.border,
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: p.border, width: p.borderWidth),
      ),
    ),
  );
}

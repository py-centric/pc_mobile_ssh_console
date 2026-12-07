import 'package:flutter/material.dart';

enum PycThemeMode { dark, light, highContrast }

ThemeData buildPycTheme(PycThemeMode mode) {
  switch (mode) {
    case PycThemeMode.light:
      return ThemeData(
        brightness: Brightness.light,
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF6D28D9),
          onPrimary: Colors.white,
          secondary: Color(0xFF0891B2),
          surface: Colors.white,
        ),
        useMaterial3: true,
      );
    case PycThemeMode.highContrast:
      return ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.highContrastDark(
          primary: Color(0xFFFFD54F),
          onPrimary: Colors.black,
          secondary: Color(0xFF67E8F9),
          surface: Colors.black,
        ),
        useMaterial3: true,
      );
    case PycThemeMode.dark:
      return ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0E14),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7C3AED),
          onPrimary: Colors.white,
          secondary: Color(0xFF06B6D4),
          surface: Color(0xFF121722),
        ),
        useMaterial3: true,
      );
  }
}

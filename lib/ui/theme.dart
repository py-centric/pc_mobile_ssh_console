/// M3E Tri-Theme (Material 3 Extended) + Calm Mode for pc_mobile_ssh_console.
/// Supports Dark, Light, and High-Contrast AAA accessibility themes.
/// Uses Color.fromARGB instead of deprecated withOpacity.

// ignore: deprecated_member_use
import 'package:flutter/material.dart' hide Color;

/// Tri-theme mode enumeration.
enum TriThemeMode { dark, light, highContrastAAA, calm }

/// Tri-theme color scheme based on Material 3 Extended accessibility guidelines.
class TriTheme {
  final TriThemeMode mode;
  final Color scaffoldBackground;
  final Color surface;
  final Color onScaffold;
  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color onSecondary;
  final Color error;
  final Color onError;
  final Color surfaceVariant;
  final Color onSurfaceVariant;
  final Color background;
  final Color onBackground;

  /// Dark theme: deep charcoal for low-light coding environments.
  TriTheme.dark()
    : mode = TriThemeMode.dark,
      scaffoldBackground = const Color(0xFF111111),
      surface = const Color(0xFF1A1A1A),
      onScaffold = const Color(0xFFFFFFFF),
      primary = const Color(0xFFBB86FC),
      onPrimary = const Color(0xFF000000),
      secondary = const Color(0xFF03DAC6),
      onSecondary = const Color(0xFF000000),
      error = const Color(0xFFCF6679),
      onError = const Color(0xFF000000),
      surfaceVariant = const Color(0xFF2A2A2A),
      onSurfaceVariant = const Color(0xFFFFFFFF),
      background = const Color(0xFF121212),
      onBackground = const Color(0xFFFFFFFF);

  /// Light theme: clean white with subtle accents for day coding.
  TriTheme.light()
    : mode = TriThemeMode.light,
      scaffoldBackground = const Color(0xFFFFFFFF),
      surface = const Color(0xFFFFFFFF),
      onScaffold = const Color(0xFF000000),
      primary = const Color(0xFF6750A4),
      onPrimary = const Color(0xFFFFFFFF),
      secondary = const Color(0xFF03DAC6),
      onSecondary = const Color(0xFF000000),
      error = const Color(0xFFB00020),
      onError = const Color(0xFFFFFFFF),
      surfaceVariant = const Color(0xFFF5F5F5),
      onSurfaceVariant = const Color(0xFF000000),
      background = const Color(0xFFFFFFFF),
      onBackground = const Color(0xFF000000);

  /// High-Contrast AAA theme: maximum contrast for visual accessibility.
  TriTheme.highContrastAAA()
    : mode = TriThemeMode.highContrastAAA,
      scaffoldBackground = const Color(0xFF000000),
      surface = const Color(0xFF000000),
      onScaffold = const Color(0xFFFFFFFE),
      primary = const Color(0xFFFFFFFF),
      onPrimary = const Color(0xFF000000),
      secondary = const Color(0xFFFFFFFE),
      onSecondary = const Color(0xFF000000),
      error = const Color(0xFFFFFFFF),
      onError = const Color(0xFF000000),
      surfaceVariant = const Color(0xFFFFFFFE),
      onSurfaceVariant = const Color(0xFF000000),
      background = const Color(0xFF000000),
      onBackground = const Color(0xFFFFFFFE);

  /// Calm mode: desaturated, low-stimulation mode for reduced eye strain.
  TriTheme.calm()
    : mode = TriThemeMode.calm,
      scaffoldBackground = const Color(0xFFFAF9F6),
      surface = const Color(0xFFF5F5F0),
      onScaffold = const Color(0xFF1A1A1A),
      primary = const Color(0xFF6B4B5B),
      onPrimary = const Color(0xFFFFFFFF),
      secondary = const Color(0xFF4A90E2),
      onSecondary = const Color(0xFFFFFFFF),
      error = const Color(0xFFB00020),
      onError = const Color(0xFFFFFFFF),
      surfaceVariant = const Color(0xFFE0E0E0),
      onSurfaceVariant = const Color(0xFF1A1A1A),
      background = const Color(0xFFFAF9F6),
      onBackground = const Color(0xFF1A1A1A);

  /// Get the current theme based on mode.
  static TriTheme of(TriThemeMode mode) {
    switch (mode) {
      case TriThemeMode.dark:
        return TriTheme.dark();
      case TriThemeMode.light:
        return TriTheme.light();
      case TriThemeMode.highContrastAAA:
        return TriTheme.highContrastAAA();
      case TriThemeMode.calm:
        return TriTheme.calm();
    }
  }

  /// Apply theme colors to a [ThemeData] object.
  ThemeData toThemeData({double devicePixelRatio = 1.0}) {
    return ThemeData(
      useMaterial3: true,
      brightness: _modeToBrightness(mode),
      scaffoldBackgroundColor: scaffoldBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: _modeToBrightness(mode),
        primary: primary,
        secondary: secondary,
        surface: surface,
        onSurface: onScaffold,
        error: error,
      ),
    );
  }

  Brightness _modeToBrightness(TriThemeMode mode) {
    switch (mode) {
      case TriThemeMode.dark:
        return Brightness.dark;
      case TriThemeMode.light:
        return Brightness.light;
      case TriThemeMode.highContrastAAA:
        return Brightness.dark;
      case TriThemeMode.calm:
        return Brightness.light;
    }
  }
}

/// Calm mode toggle button widget.
class CalmModeToggle extends StatefulWidget {
  final ValueChanged<TriThemeMode> onModeChanged;
  const CalmModeToggle({required this.onModeChanged, Key? key})
    : super(key: key);

  @override
  State<CalmModeToggle> createState() => _CalmModeToggleState();
}

class _CalmModeToggleState extends State<CalmModeToggle> {
  TriThemeMode _mode = TriThemeMode.dark;

  @override
  Widget build(BuildContext context) {
    final theme = TriTheme.of(_mode);
    final Color toggleBg =
        _mode == TriThemeMode.calm ? theme.primary : theme.surface;
    final Color toggleFg =
        _mode == TriThemeMode.calm ? theme.onPrimary : theme.onScaffold;

    return Tooltip(
      message: 'Toggle Calm Mode',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: toggleBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.onBackground, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _mode == TriThemeMode.calm
                    ? Icons.cloud_off_outlined
                    : Icons.dark_mode_outlined,
                size: 18,
                color: toggleFg,
              ),
              const SizedBox(width: 6),
              Text(
                _mode == TriThemeMode.calm ? 'Calm' : _mode.name,
                style: TextStyle(
                  color: toggleFg,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Colored container widget that applies theme colors.
class ColoredContainer extends StatelessWidget {
  final Color color;
  final Widget child;

  const ColoredContainer({required this.color, required this.child, Key? key})
    : super(key: key);

  @override
  Widget build(BuildContext context) => Container(color: color, child: child);
}
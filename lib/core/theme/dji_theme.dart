import 'package:flutter/material.dart';

class DjiTheme {
  static const Color bgDeep = Color(0xFF09111E);
  static const Color bgPrimary = bgDeep;
  static const Color bgSurface = Color(0xFF111B2E);
  static const Color bgCard = Color(0xFF162238);
  static const Color hudPanel = Color(0xC90B1220);
  static const Color hudPanelLight = Color(0x99121C2E);
  static const Color borderSubtle = Color(0x3394A3B8);

  static const Color djiBlue = Color(0xFF0070F3);
  static const Color djiCyan = Color(0xFF38BDF8);
  static const Color greenSafe = Color(0xFF10B981);
  static const Color amberWarn = Color(0xFFF59E0B);
  static const Color redCritical = Color(0xFFEF4444);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  static const TextStyle tabularMono = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
    color: textPrimary,
    fontWeight: FontWeight.w600,
  );

  static ThemeData get darkTheme => buildTheme();

  static ThemeData buildTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgDeep,
      primaryColor: djiBlue,
      colorScheme: const ColorScheme.dark(
        primary: djiBlue,
        secondary: djiCyan,
        surface: bgSurface,
        error: redCritical,
      ),
      fontFamily: 'Roboto',
      useMaterial3: true,
    );
  }
}

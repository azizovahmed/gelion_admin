import 'package:flutter/material.dart';

/// Gelion admin palette — warm orange accent, cream surfaces.
class AppColors {
  AppColors._();

  /// Brand accent seed (used by [ColorScheme.fromSeed] in dark mode).
  static const Color accentSeed = primary;

  // Primary brand (orange family)
  static const Color primary = Color(0xFFD97706);
  static const Color primaryBright = Color(0xFFFF8A1C);
  static const Color primaryDark = Color(0xFFB45309);
  static const Color primarySoft = Color(0xFFF3E4CC);
  static const Color primaryGlow = Color(0xFFFFEDD5);

  // Surface
  static const Color cream = Color(0xFFF7F4EF);
  static const Color creamDeep = Color(0xFFF3E4CC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color divider = Color(0xFFE8D7BA);

  // Text
  static const Color textPrimary = Color(0xFF3A2A1C);
  static const Color textSecondary = Color(0xFF8D7B68);
  static const Color textMuted = Color(0xFF8D7B68);

  // Semantic
  static const Color success = Color(0xFF2EBD7B);
  static const Color successSoft = Color(0xFFD9F4E5);
  static const Color warning = Color(0xFFF6B73C);
  static const Color warningSoft = Color(0xFFFFEFC9);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF3A86FF);
  static const Color infoSoft = Color(0xFFDDE9FF);

  // Dark mode
  static const Color darkBg = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1E1E1E);
  static const Color darkCard = Color(0xFF252525);
  static const Color darkDivider = Color(0xFF3A3A3A);
  static const Color darkText = Color(0xFFF5F5F5);
  static const Color darkTextSecondary = Color(0xFFB0B0B0);

  // Chart palette
  static const List<Color> chartPalette = [
    Color(0xFFD97706),
    Color(0xFFFF8A1C),
    Color(0xFFB45309),
    Color(0xFF2EBD7B),
    Color(0xFF3A86FF),
    Color(0xFF8D7B68),
  ];

  // Gradients
  static const LinearGradient sidebarGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [white, cream],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryBright, primary],
  );

  static const LinearGradient cardHighlight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryBright, primaryDark],
  );

  static const LinearGradient creamGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cream, creamDeep],
  );
}

import 'package:flutter/material.dart';

extension AppThemeContext on BuildContext {
  ThemeData get appThemeData => Theme.of(this);
  ColorScheme get colorScheme => appThemeData.colorScheme;
  bool get isDarkTheme => appThemeData.brightness == Brightness.dark;

  Color get accentColor => colorScheme.primary;
  Color get accentDark => colorScheme.secondary;
  Color get accentSoft => colorScheme.primary.withValues(alpha: 0.12);
  Color get accentGlow => colorScheme.primary.withValues(alpha: 0.08);

  LinearGradient get accentGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [colorScheme.primary, colorScheme.secondary],
      );

  LinearGradient get accentCardHighlight => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(colorScheme.primary, Colors.white, 0.15)!,
          colorScheme.primary,
        ],
      );

  Color accentWithAlpha(double alpha) =>
      colorScheme.primary.withValues(alpha: alpha);
}

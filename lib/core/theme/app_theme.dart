import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = isDark
        ? ColorScheme.fromSeed(
            seedColor: AppColors.accentSeed,
            brightness: Brightness.dark,
            surface: AppColors.darkSurface,
          )
        : const ColorScheme(
            brightness: Brightness.light,
            primary: AppColors.primary,
            onPrimary: Colors.white,
            primaryContainer: AppColors.primarySoft,
            onPrimaryContainer: AppColors.textPrimary,
            secondary: AppColors.primaryBright,
            onSecondary: Colors.white,
            secondaryContainer: AppColors.primaryGlow,
            onSecondaryContainer: AppColors.textPrimary,
            tertiary: AppColors.primaryDark,
            onTertiary: Colors.white,
            surface: AppColors.cream,
            onSurface: AppColors.textPrimary,
            onSurfaceVariant: AppColors.textSecondary,
            outline: AppColors.divider,
            outlineVariant: AppColors.divider,
            error: AppColors.danger,
            onError: Colors.white,
            surfaceContainerHighest: AppColors.creamDeep,
          );
    final buttonColor =
        isDark ? scheme.primary : AppColors.primaryBright;

    final base = isDark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
    final onSurface = isDark ? AppColors.darkText : AppColors.textPrimary;
    final onSurfaceMuted =
        isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
    final surfaceCard = isDark ? AppColors.darkCard : AppColors.card;
    final divider = isDark ? AppColors.darkDivider : AppColors.divider;

    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: onSurface,
      displayColor: onSurface,
    );

    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

    final elevatedStyle = ButtonStyle(
      elevation: const WidgetStatePropertyAll(0),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      ),
      textStyle: const WidgetStatePropertyAll(TextStyle(
        fontWeight: FontWeight.w700,
        fontSize: 14,
        letterSpacing: .2,
      )),
      shape: WidgetStatePropertyAll(shape),
      foregroundColor: WidgetStatePropertyAll(scheme.onPrimary),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return scheme.onSurface.withValues(alpha: 0.12);
        }
        if (states.contains(WidgetState.pressed)) {
          return buttonColor.withValues(alpha: 0.82);
        }
        if (states.contains(WidgetState.hovered)) {
          return Color.alphaBlend(
            Colors.white.withValues(alpha: isDark ? 0.1 : 0.14),
            buttonColor,
          );
        }
        if (states.contains(WidgetState.focused)) {
          return buttonColor;
        }
        return buttonColor;
      }),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return scheme.onPrimary.withValues(alpha: 0.12);
        }
        if (states.contains(WidgetState.hovered)) {
          return scheme.onPrimary.withValues(alpha: 0.08);
        }
        if (states.contains(WidgetState.focused)) {
          return scheme.onPrimary.withValues(alpha: 0.1);
        }
        return null;
      }),
    );

    final outlinedStyle = OutlinedButton.styleFrom(
      foregroundColor: onSurface,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      shape: shape,
    ).copyWith(
      side: WidgetStateProperty.resolveWith((states) {
        final color = states.contains(WidgetState.focused) ||
                states.contains(WidgetState.hovered)
            ? scheme.primary.withValues(alpha: 0.6)
            : divider;
        return BorderSide(color: color);
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return scheme.primary;
        }
        return onSurface;
      }),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return scheme.primary.withValues(alpha: 0.12);
        }
        if (states.contains(WidgetState.hovered)) {
          return scheme.primary.withValues(alpha: 0.06);
        }
        return null;
      }),
    );

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? AppColors.darkBg : AppColors.cream,
      canvasColor: isDark ? AppColors.darkBg : AppColors.cream,
      dividerColor: divider,
      splashColor: scheme.primary.withValues(alpha: 0.1),
      highlightColor: scheme.primary.withValues(alpha: 0.06),
      hoverColor: scheme.primary.withValues(alpha: 0.06),
      focusColor: scheme.primary.withValues(alpha: 0.1),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AppColors.darkBg : AppColors.cream,
        foregroundColor: onSurface,
        elevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceCard,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: TextStyle(color: onSurfaceMuted, fontSize: 14),
        labelStyle: TextStyle(color: onSurfaceMuted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.error, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: elevatedStyle),
      filledButtonTheme: FilledButtonThemeData(style: elevatedStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(style: outlinedStyle),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
        ).copyWith(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return onSurface.withValues(alpha: 0.38);
            }
            if (states.contains(WidgetState.pressed)) {
              return scheme.primary.withValues(alpha: 0.78);
            }
            if (states.contains(WidgetState.hovered)) {
              return Color.alphaBlend(
                scheme.primary.withValues(alpha: 0.15),
                scheme.primary,
              );
            }
            return scheme.primary;
          }),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return scheme.primary.withValues(alpha: 0.12);
            }
            if (states.contains(WidgetState.hovered)) {
              return scheme.primary.withValues(alpha: 0.06);
            }
            return null;
          }),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: onSurfaceMuted,
        indicatorColor: scheme.primary,
      ),
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return scheme.onPrimary;
          }
          return isDark ? AppColors.darkTextSecondary : AppColors.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? scheme.primary : AppColors.primaryBright;
          }
          return divider;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return (isDark ? scheme.primary : AppColors.primaryBright)
                .withValues(alpha: 0.4);
          }
          return divider;
        }),
      ),
      iconTheme: IconThemeData(color: onSurface),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: onSurface,
        contentTextStyle: TextStyle(
          color: isDark ? AppColors.darkBg : Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

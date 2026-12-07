import 'package:flutter/material.dart';

/// Dark Emerald & Slate palette.
class FormaColors {
  FormaColors._();
  static const background = Color(0xFF091714);
  static const card = Color(0xFF122621);
  static const cardRaised = Color(0xFF18312B);
  static const emerald = Color(0xFF10B981);
  static const amber = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
  static const textPrimary = Color(0xFFF8FAFC);
  static const textSecondary = Color(0xFF94A3B8);

  /// >= 75 أخضر، 50–74 عنبري، < 50 أحمر
  static Color readiness(int? score) {
    if (score == null) return textSecondary;
    if (score >= 75) return emerald;
    if (score >= 50) return amber;
    return danger;
  }
}

ThemeData formaTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: FormaColors.background,
    colorScheme: base.colorScheme.copyWith(
      primary: FormaColors.emerald,
      secondary: FormaColors.amber,
      error: FormaColors.danger,
      surface: FormaColors.card,
      onSurface: FormaColors.textPrimary,
    ),
    cardTheme: const CardThemeData(
      color: FormaColors.card,
      elevation: 0,
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(16))),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: FormaColors.background,
      foregroundColor: FormaColors.textPrimary,
      elevation: 0,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: FormaColors.textPrimary,
      displayColor: FormaColors.textPrimary,
    ),
  );
}

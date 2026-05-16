import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Semantic aliases for widgets that predate [AppThemeColors].
class AppColors {
  AppColors._();

  static const Color primary = AppThemeColors.navyPrimary;
  static const Color primaryDark = Color(0xFF12121F);
  static const Color secondary = AppThemeColors.navyMid;
  static const Color tertiary = Color(0xFFFFB300);

  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = AppThemeColors.infoText;

  static const Color lightBg = AppThemeColors.bgPage;
  static const Color lightSurface = AppThemeColors.bgCard;
  static const Color lightSurfaceAlt = AppThemeColors.bgChip;
  static const Color lightBorder = AppThemeColors.borderLight;
  static const Color lightText = AppThemeColors.textPrimary;
  static const Color lightSubtext = AppThemeColors.textSecondary;

  static const Color darkBg = AppThemeColors.darkPage;
  static const Color darkSurface = AppThemeColors.darkCard;
  static const Color darkSurfaceAlt = AppThemeColors.darkInput;
  static const Color darkBorder = AppThemeColors.darkBorder;
  static const Color darkText = AppThemeColors.darkText;
  static const Color darkSubtext = AppThemeColors.darkTextSecondary;

  static const LinearGradient primaryGradient = AppThemeColors.navyHero;

  static const LinearGradient sunsetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2D3A5A), Color(0xFF3D4A6A)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppThemeColors.navyPrimary, AppThemeColors.navyMid],
  );

  static const Color occLow = Color(0xFF22C55E);
  static const Color occMedium = Color(0xFFF59E0B);
  static const Color occHigh = Color(0xFFEF4444);
}

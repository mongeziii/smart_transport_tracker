import 'package:flutter/material.dart';

/// Centralised colour palette. Keeping these as pure tokens means
/// the theme files stay declarative and the rest of the app never
/// reaches for raw hex codes.
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF1E88E5); // confident blue
  static const Color primaryDark = Color(0xFF1565C0);
  static const Color secondary = Color(0xFF00BFA5); // teal accent
  static const Color tertiary = Color(0xFFFFB300); // amber

  // Semantic
  static const Color success = Color(0xFF22C55E);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Light theme
  static const Color lightBg = Color(0xFFF6F8FB);
  static const Color lightSurface = Colors.white;
  static const Color lightSurfaceAlt = Color(0xFFF1F4F9);
  static const Color lightBorder = Color(0xFFE3E8EF);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightSubtext = Color(0xFF64748B);

  // Dark theme
  static const Color darkBg = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF111A2C);
  static const Color darkSurfaceAlt = Color(0xFF182238);
  static const Color darkBorder = Color(0xFF243049);
  static const Color darkText = Color(0xFFE2E8F0);
  static const Color darkSubtext = Color(0xFF94A3B8);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E88E5), Color(0xFF00BFA5)],
  );

  static const LinearGradient sunsetGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF7A59), Color(0xFFFFB300)],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1E88E5), Color(0xFF1565C0)],
  );

  // Occupancy
  static const Color occLow = Color(0xFF22C55E);
  static const Color occMedium = Color(0xFFF59E0B);
  static const Color occHigh = Color(0xFFEF4444);
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Premium transport UI design tokens (light-first).
class AppThemeColors {
  AppThemeColors._();

  static const bgPage = Color(0xFFF5F5F7);
  static const bgCard = Color(0xFFFFFFFF);
  static const bgInput = Color(0xFFF7F7FA);
  static const bgChip = Color(0xFFEBEBEF);
  static const navyPrimary = Color(0xFF1A1A2E);
  static const navyMid = Color(0xFF2D3A5A);
  static const navyLight = Color(0xFF3D4A6A);
  static const navyMuted = Color(0xFF6B7FAA);
  static const accentGreen = Color(0xFF4ADE80);
  static const accentRed = Color(0xFFF87171);
  static const textPrimary = Color(0xFF1A1A1A);
  static const textSecondary = Color(0xFF888888);
  static const textHint = Color(0xFFC0C0C8);
  static const borderLight = Color(0xFFEBEBEF);
  static const successBg = Color(0xFFDCFCE7);
  static const successText = Color(0xFF166534);
  static const warningBg = Color(0xFFFEF9EE);
  static const warningText = Color(0xFF92400E);
  static const errorBg = Color(0xFFFEE2E2);
  static const errorText = Color(0xFF991B1B);
  static const infoBg = Color(0xFFEEF2FF);
  static const infoText = Color(0xFF3730A3);

  // Dark surfaces
  static const darkPage = Color(0xFF0F1117);
  static const darkCard = Color(0xFF1A1D27);
  static const darkInput = Color(0xFF232733);
  static const darkBorder = Color(0xFF2E3444);
  static const darkText = Color(0xFFF1F3F8);
  static const darkTextSecondary = Color(0xFF9AA3B5);

  static const LinearGradient navyHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [navyPrimary, navyMid],
  );
}

/// Layout radii and elevation helpers.
class AppTokens {
  AppTokens._();

  static const double radiusSm = 14;
  static const double radiusMd = 18;
  static const double radiusLg = 22;
  static const double radiusXl = 24;

  static List<BoxShadow> cardShadowLight({double opacity = 0.06}) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: opacity),
          blurRadius: 24,
          offset: const Offset(0, 8),
          spreadRadius: -4,
        ),
      ];

  static List<BoxShadow> cardShadowDark() => [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.35),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
}

class AppTheme {
  AppTheme._();

  static ThemeData get light => _buildLight();
  static ThemeData get dark => _buildDark();

  static TextTheme _interTextTheme(Brightness brightness) {
    final base = brightness == Brightness.dark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;
    return GoogleFonts.interTextTheme(base).apply(
      bodyColor: brightness == Brightness.dark
          ? AppThemeColors.darkText
          : AppThemeColors.textPrimary,
      displayColor: brightness == Brightness.dark
          ? AppThemeColors.darkText
          : AppThemeColors.textPrimary,
    );
  }

  static TextTheme _refineText(TextTheme text) {
    return text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
      headlineSmall: text.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: text.bodyLarge?.copyWith(height: 1.4),
      bodyMedium: text.bodyMedium?.copyWith(height: 1.4),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }

  static ThemeData _buildLight() {
    final textTheme = _refineText(_interTextTheme(Brightness.light));

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: GoogleFonts.inter().fontFamily,
      scaffoldBackgroundColor: AppThemeColors.bgPage,
      canvasColor: AppThemeColors.bgPage,
      colorScheme: const ColorScheme.light(
        primary: AppThemeColors.navyPrimary,
        onPrimary: Colors.white,
        secondary: AppThemeColors.navyMid,
        onSecondary: Colors.white,
        surface: AppThemeColors.bgCard,
        onSurface: AppThemeColors.textPrimary,
        onSurfaceVariant: AppThemeColors.textSecondary,
        error: AppThemeColors.accentRed,
        outline: AppThemeColors.borderLight,
      ),
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      appBarTheme: AppBarTheme(
        backgroundColor: AppThemeColors.navyPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: GoogleFonts.inter(
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppThemeColors.bgCard,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: const BorderSide(color: AppThemeColors.borderLight, width: 0.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppThemeColors.navyPrimary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppThemeColors.textSecondary,
          side: const BorderSide(color: AppThemeColors.borderLight),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppThemeColors.navyPrimary,
          textStyle: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppThemeColors.bgInput,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: textTheme.bodyMedium?.copyWith(color: AppThemeColors.textHint),
        labelStyle:
            textTheme.bodyMedium?.copyWith(color: AppThemeColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEAEAF0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFEAEAF0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppThemeColors.navyPrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppThemeColors.accentRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppThemeColors.accentRed, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppThemeColors.bgChip,
        selectedColor: AppThemeColors.navyPrimary.withValues(alpha: 0.12),
        labelStyle: textTheme.labelLarge?.copyWith(
          color: AppThemeColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        side: const BorderSide(color: AppThemeColors.borderLight),
        showCheckmark: false,
      ),
      dividerTheme: const DividerThemeData(
        color: AppThemeColors.borderLight,
        thickness: 1,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppThemeColors.bgCard,
        selectedItemColor: AppThemeColors.navyPrimary,
        unselectedItemColor: AppThemeColors.textSecondary,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppThemeColors.navyPrimary,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppThemeColors.navyPrimary,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppThemeColors.navyPrimary,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        ),
      ),
    );
  }

  static ThemeData _buildDark() {
    final textTheme = _refineText(_interTextTheme(Brightness.dark));

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: GoogleFonts.inter().fontFamily,
      scaffoldBackgroundColor: AppThemeColors.darkPage,
      canvasColor: AppThemeColors.darkPage,
      colorScheme: const ColorScheme.dark(
        primary: AppThemeColors.navyLight,
        onPrimary: Colors.white,
        secondary: AppThemeColors.navyMuted,
        surface: AppThemeColors.darkCard,
        onSurface: AppThemeColors.darkText,
        onSurfaceVariant: AppThemeColors.darkTextSecondary,
        error: AppThemeColors.accentRed,
        outline: AppThemeColors.darkBorder,
      ),
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppThemeColors.darkCard,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppThemeColors.darkText,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: AppThemeColors.darkText,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppThemeColors.darkCard,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          side: const BorderSide(color: AppThemeColors.darkBorder, width: 0.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppThemeColors.navyLight,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppThemeColors.darkTextSecondary,
          side: const BorderSide(color: AppThemeColors.darkBorder),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppThemeColors.darkInput,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppThemeColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppThemeColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: AppThemeColors.navyMuted, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppThemeColors.darkInput,
        selectedColor: AppThemeColors.navyLight.withValues(alpha: 0.25),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        side: const BorderSide(color: AppThemeColors.darkBorder),
      ),
      dividerTheme: const DividerThemeData(color: AppThemeColors.darkBorder),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppThemeColors.darkCard,
        contentTextStyle:
            textTheme.bodyMedium?.copyWith(color: AppThemeColors.darkText),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

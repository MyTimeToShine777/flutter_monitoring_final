/*
 * App Theme - Skeuomorphism + Claymorphism Design System
 * ======================================================
 * Beautiful 3D clay surfaces with soft shadows,
 * warm tones, and skeuomorphic depth cues.
 */

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ──────────────────────────────────────────────
  // CLAY COLOR PALETTE
  // ──────────────────────────────────────────────

  // Primary — Soft Indigo
  static const Color primaryColor = Color(0xFF6366F1);
  static const Color primaryLight = Color(0xFF818CF8);
  static const Color primaryDark = Color(0xFF4F46E5);

  // Secondary — Soft Teal
  static const Color secondaryColor = Color(0xFF14B8A6);
  static const Color secondaryLight = Color(0xFF5EEAD4);
  static const Color secondaryDark = Color(0xFF0D9488);

  // Accent — Soft Rose
  static const Color accentColor = Color(0xFFF472B6);
  static const Color accentLight = Color(0xFFFBCFE8);
  static const Color accentDark = Color(0xFFEC4899);

  // Clay Surface Colors
  static const Color clayBase = Color(0xFFE0E5EC);        // Main clay surface
  static const Color clayLight = Color(0xFFEDF0F5);       // Lighter clay
  static const Color clayDark = Color(0xFFD1D5DB);        // Darker clay
  static const Color clayBackground = Color(0xFFE8EAF0);  // Page background

  // Dark Theme Clay
  static const Color clayBaseDark = Color(0xFF222630);
  static const Color clayLightDark = Color(0xFF2D3240);
  static const Color clayDarkDark = Color(0xFF191C24);
  static const Color clayBackgroundDark = Color(0xFF1A1C23);

  // Text Colors
  static const Color textPrimaryLight = Color(0xFF1E293B);
  static const Color textSecondaryLight = Color(0xFF64748B);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);

  // Status Colors — Softer tones
  static const Color success = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color error = Color(0xFFF87171);
  static const Color info = Color(0xFF60A5FA);

  // ──────────────────────────────────────────────
  // GRADIENTS
  // ──────────────────────────────────────────────

  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  );

  static const LinearGradient warmGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFF472B6), Color(0xFFFBBF24)],
  );

  static const LinearGradient oceanGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6366F1), Color(0xFF14B8A6)],
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFEDF0F5), Color(0xFFD8DCE5)],
  );

  // ──────────────────────────────────────────────
  // CLAY SHADOW HELPERS
  // ──────────────────────────────────────────────

  static BoxDecoration clayRaised({
    double radius = 20,
    Color? color,
    bool isDark = false,
  }) {
    final base = color ?? (isDark ? clayBaseDark : clayBase);
    return BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: isDark ? const Color(0xFF15171D) : const Color(0xFFBEC3CE), // Darker bottom edge
          offset: const Offset(4, 4),
          blurRadius: 10,
          spreadRadius: 0,
        ),
        BoxShadow(
          color: isDark ? const Color(0xFF2E3443) : Colors.white, // Lighter top edge
          offset: const Offset(-4, -4),
          blurRadius: 10,
          spreadRadius: 0,
        ),
      ],
    );
  }

  static BoxDecoration claySunken({
    double radius = 20,
    Color? color,
    bool isDark = false,
  }) {
    final base = color ?? (isDark ? clayBaseDark : clayBase);
    return BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        // Inner shadow effect simulated by reversing the colors and tightening the blur
        BoxShadow(
          color: isDark ? const Color(0xFF15171D) : const Color(0xFFBEC3CE),
          offset: const Offset(2, 2),
          blurRadius: 4,
          spreadRadius: -1,
        ),
        BoxShadow(
          color: isDark ? const Color(0xFF2E3443) : Colors.white,
          offset: const Offset(-2, -2),
          blurRadius: 4,
          spreadRadius: -1,
        ),
      ],
    );
  }

  /// Flat clay surface — minimal depth
  static BoxDecoration clayFlat({
    double radius = 16,
    Color? color,
    bool isDark = false,
  }) {
    final base = color ?? (isDark ? clayBaseDark : clayBase);
    return BoxDecoration(
      color: base,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: isDark ? Colors.black26 : const Color(0xFFBEC3CE).withOpacity(0.5),
          offset: const Offset(2, 2),
          blurRadius: 6,
        ),
        BoxShadow(
          color: isDark ? const Color(0xFF353849).withOpacity(0.5) : Colors.white.withOpacity(0.8),
          offset: const Offset(-2, -2),
          blurRadius: 6,
        ),
      ],
    );
  }

  /// Skeuomorphic text field decoration — sunken inset
  static InputDecoration skeuTextField({
    required String label,
    required IconData icon,
    Widget? suffixIcon,
    bool isDark = false,
  }) {
    final base = isDark ? clayBaseDark : clayBase;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(
        color: isDark ? textSecondaryDark : textSecondaryLight,
        fontSize: 14.sp,
      ),
      prefixIcon: Icon(icon, color: isDark ? textSecondaryDark : textSecondaryLight),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark ? const Color(0xFF191C24) : const Color(0xFFD5DAE3),
      contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16.r),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16.r),
        borderSide: BorderSide(
          color: isDark ? Colors.black26 : const Color(0xFFBEC3CE),
          width: 1,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16.r),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16.r),
        borderSide: const BorderSide(color: error, width: 2),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // LIGHT THEME
  // ──────────────────────────────────────────────

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: clayBackground,
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: clayBase,
        error: error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimaryLight,
        onError: Colors.white,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: clayBackground,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.w700,
          color: textPrimaryLight,
          letterSpacing: 0.5,
        ),
        iconTheme: const IconThemeData(color: textPrimaryLight),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        color: clayBase,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          textStyle: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: primaryColor, width: 2),
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFD5DAE3),
        contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: const BorderSide(color: Color(0xFFBEC3CE)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: const BorderSide(color: error, width: 2),
        ),
        hintStyle: TextStyle(fontSize: 14.sp, color: textSecondaryLight),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primaryColor,
        unselectedLabelColor: textSecondaryLight,
        indicatorColor: primaryColor,
        labelStyle: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 12.sp),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.spaceGrotesk(fontSize: 32.sp, fontWeight: FontWeight.bold, color: textPrimaryLight, letterSpacing: -0.5),
        displayMedium: GoogleFonts.spaceGrotesk(fontSize: 28.sp, fontWeight: FontWeight.bold, color: textPrimaryLight),
        displaySmall: GoogleFonts.spaceGrotesk(fontSize: 24.sp, fontWeight: FontWeight.bold, color: textPrimaryLight),
        headlineLarge: GoogleFonts.spaceGrotesk(fontSize: 22.sp, fontWeight: FontWeight.w700, color: textPrimaryLight),
        headlineMedium: GoogleFonts.spaceGrotesk(fontSize: 20.sp, fontWeight: FontWeight.w600, color: textPrimaryLight),
        headlineSmall: GoogleFonts.spaceGrotesk(fontSize: 18.sp, fontWeight: FontWeight.w600, color: textPrimaryLight),
        titleLarge: GoogleFonts.dmSans(fontSize: 16.sp, fontWeight: FontWeight.w600, color: textPrimaryLight),
        titleMedium: GoogleFonts.dmSans(fontSize: 14.sp, fontWeight: FontWeight.w500, color: textPrimaryLight),
        bodyLarge: GoogleFonts.dmSans(fontSize: 16.sp, color: textPrimaryLight),
        bodyMedium: GoogleFonts.dmSans(fontSize: 14.sp, color: textPrimaryLight),
        bodySmall: GoogleFonts.dmSans(fontSize: 12.sp, color: textSecondaryLight),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // DARK THEME
  // ──────────────────────────────────────────────

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: clayBackgroundDark,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: clayBaseDark,
        error: error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimaryDark,
        onError: Colors.white,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: clayBackgroundDark,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 20.sp,
          fontWeight: FontWeight.w700,
          color: textPrimaryDark,
          letterSpacing: 0.5,
        ),
        iconTheme: const IconThemeData(color: textPrimaryDark),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        color: clayBaseDark,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: clayDarkDark,
        contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: BorderSide(color: Colors.grey.shade800),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16.r),
          borderSide: const BorderSide(color: primaryColor, width: 2),
        ),
        hintStyle: TextStyle(fontSize: 14.sp, color: textSecondaryDark),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primaryLight,
        unselectedLabelColor: textSecondaryDark,
        indicatorColor: primaryLight,
        labelStyle: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 12.sp),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.spaceGrotesk(fontSize: 32.sp, fontWeight: FontWeight.bold, color: textPrimaryDark),
        displayMedium: GoogleFonts.spaceGrotesk(fontSize: 28.sp, fontWeight: FontWeight.bold, color: textPrimaryDark),
        displaySmall: GoogleFonts.spaceGrotesk(fontSize: 24.sp, fontWeight: FontWeight.bold, color: textPrimaryDark),
        headlineLarge: GoogleFonts.spaceGrotesk(fontSize: 22.sp, fontWeight: FontWeight.w700, color: textPrimaryDark),
        headlineMedium: GoogleFonts.spaceGrotesk(fontSize: 20.sp, fontWeight: FontWeight.w600, color: textPrimaryDark),
        headlineSmall: GoogleFonts.spaceGrotesk(fontSize: 18.sp, fontWeight: FontWeight.w600, color: textPrimaryDark),
        titleLarge: GoogleFonts.dmSans(fontSize: 16.sp, fontWeight: FontWeight.w600, color: textPrimaryDark),
        titleMedium: GoogleFonts.dmSans(fontSize: 14.sp, fontWeight: FontWeight.w500, color: textPrimaryDark),
        bodyLarge: GoogleFonts.dmSans(fontSize: 16.sp, color: textPrimaryDark),
        bodyMedium: GoogleFonts.dmSans(fontSize: 14.sp, color: textPrimaryDark),
        bodySmall: GoogleFonts.dmSans(fontSize: 12.sp, color: textSecondaryDark),
      ),
    );
  }
}

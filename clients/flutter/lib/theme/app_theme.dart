import 'package:flutter/material.dart';

class AppTheme {
  // Filimo Minimal Dark Palette
  static const Color background = Color(0xFF0B0C10);
  static const Color surface = Color(0xFF151722);
  static const Color surfaceElevated = Color(0xFF1D202F);
  static const Color primary = Color(0xFFFFA41B); // Filimo signature warm amber
  static const Color primaryDark = Color(0xFFFF8500);
  static const Color accent = Color(0xFFFF6A00);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color textMuted = Color(0xFF6B7280);

  static const Color ratingStar = Color(0xFFF59E0B);
  static const Color badgeDubbed = Color(0xFF10B981);
  static const Color badgeSubtitled = Color(0xFF3B82F6);
  static const Color badgeGlass = Color(0x2AFFFFFF);

  static const String fontFamily = 'Vazirmatn';

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: accent,
        surface: surface,
        background: background,
        onPrimary: Colors.black,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xE612141D),
        elevation: 12,
        selectedItemColor: primary,
        unselectedItemColor: textMuted,
        selectedLabelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
        type: BottomNavigationBarType.fixed,
      ),
      cardTheme: CardTheme(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}

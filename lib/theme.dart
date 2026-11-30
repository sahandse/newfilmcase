import 'package:flutter/material.dart';

/// Narenj Design System - Single Source of Truth
/// Matches film-app-ui.html reference specifications exactly.
abstract final class NarenjTheme {
  // Brand Colors
  static const Color background = Color(0xFF0B0B0D);
  static const Color card = Color(0xFF18181C);
  static const Color orange = Color(0xFFFF6A00);
  static const Color text = Color(0xFFF5F5F7);
  static const Color muted = Color(0xFF9B9BA5);
  static const Color secondary = Color(0x1FFFFFFF); // White 12% opacity
  static const Color chip = Color(0x14FFFFFF);      // White 8% opacity

  // Community Badge Colors
  static const Color bronze = Color(0xFFCD7F32);
  static const Color silver = Color(0xFFC0C0C0);
  static const Color gold = Color(0xFFFFB703);

  // Focus & Glow Colors (for Android TV)
  static const Color tvFocusBorder = Color(0xFFFF6A00);
  static const Color tvFocusGlow = Color(0x66FF6A00);

  // Gradient Generator for Movies
  static Color dark(Color color) => Color.lerp(color, background, 0.82)!;
  static Color light(Color color) => Color.lerp(color, Colors.white, 0.30)!;

  // Global ThemeData (Fixed Dark Theme with Vazirmatn font)
  static ThemeData get data => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: background,
    fontFamily: 'Vazirmatn',
    colorScheme: const ColorScheme.dark(
      primary: orange,
      surface: card,
      onSurface: text,
      onPrimary: Colors.white,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: background,
      foregroundColor: text,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Vazirmatn',
        fontWeight: FontWeight.w900,
        fontSize: 20,
        color: text,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: chip,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        color: muted,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: orange,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        backgroundColor: secondary,
        foregroundColor: text,
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    cardTheme: CardTheme(
      color: card,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      labelStyle: const TextStyle(color: muted, fontFamily: 'Vazirmatn'),
      hintStyle: const TextStyle(color: muted, fontFamily: 'Vazirmatn'),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0x22FFFFFF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: orange, width: 2),
      ),
    ),
  );
}

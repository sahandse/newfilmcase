import 'package:flutter/material.dart';

abstract final class NarenjTheme {
  static const background = Color(0xFF0B0B0D);
  static const card = Color(0xFF18181C);
  static const orange = Color(0xFFFF6A00);
  static const text = Color(0xFFF5F5F7);
  static const muted = Color(0xFF9B9BA5);
  static const secondary = Color(0x1FFFFFFF);
  static const chip = Color(0x14FFFFFF);
  static Color dark(Color color) => Color.lerp(color, background, .82)!;
  static ThemeData get data => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: background,
    fontFamily: 'Vazirmatn',
    appBarTheme: const AppBarTheme(backgroundColor: background, foregroundColor: text, elevation: 0, scrolledUnderElevation: 0),
    chipTheme: ChipThemeData(backgroundColor: chip, side: BorderSide.none,
      shape: const StadiumBorder(), labelStyle: const TextStyle(color: muted,fontSize: 11),
      padding: const EdgeInsets.symmetric(horizontal: 10,vertical: 4)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
      backgroundColor: secondary,foregroundColor: text,
      textStyle: const TextStyle(fontFamily: 'Vazirmatn',fontWeight: FontWeight.w800,fontSize: 13),
      padding: const EdgeInsets.symmetric(horizontal: 18,vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    colorScheme: const ColorScheme.dark(primary: orange, surface: card, onSurface: text),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      backgroundColor: orange, foregroundColor: text,
      textStyle: const TextStyle(fontFamily: 'Vazirmatn',fontSize: 13,fontWeight: FontWeight.w800),
      padding: const EdgeInsets.symmetric(horizontal: 18,vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
  );
}

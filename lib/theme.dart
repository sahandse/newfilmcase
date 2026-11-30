import 'package:flutter/material.dart';

abstract final class FilmcaseTheme {
  static const background = Color(0xFF0B0B0D);
  static const card = Color(0xFF18181C);
  static const orange = Color(0xFFFF6A00);
  static const text = Color(0xFFF5F5F7);
  static const muted = Color(0xFF9B9BA5);
  static const secondary = Color(0x1FFFFFFF);
  static const chip = Color(0x14FFFFFF);
  static const posterRadius = 14.0, buttonRadius = 12.0, heroRadius = 22.0;
  static Color dark(Color color) => Color.lerp(color, background, .82)!;
  static ThemeData get data => ThemeData(
    brightness: Brightness.dark, scaffoldBackgroundColor: background,
    fontFamily: 'Vazirmatn',
    colorScheme: const ColorScheme.dark(primary: orange, surface: card, onSurface: text),
    textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'Vazirmatn',bodyColor: text,displayColor: text),
    appBarTheme: const AppBarTheme(backgroundColor: background,foregroundColor: text,elevation: 0,scrolledUnderElevation: 0),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.transparent,
      indicatorColor: secondary,labelTextStyle: WidgetStatePropertyAll(TextStyle(fontFamily: 'Vazirmatn',fontSize: 11))),
    inputDecorationTheme: InputDecorationTheme(filled: true,fillColor: card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(buttonRadius),borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(buttonRadius),borderSide: const BorderSide(color: orange,width: 2))),
    chipTheme: ChipThemeData(backgroundColor: chip,selectedColor: orange,side: BorderSide.none,
      shape: const StadiumBorder(),labelStyle: const TextStyle(fontFamily: 'Vazirmatn',color: text,fontSize: 11)),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(backgroundColor: secondary,foregroundColor: text,
      textStyle: const TextStyle(fontFamily: 'Vazirmatn',fontWeight: FontWeight.w800,fontSize: 13),
      padding: const EdgeInsets.symmetric(horizontal: 18,vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(buttonRadius)))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: orange,foregroundColor: text,
      textStyle: const TextStyle(fontFamily: 'Vazirmatn',fontWeight: FontWeight.w800,fontSize: 13),
      padding: const EdgeInsets.symmetric(horizontal: 18,vertical: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(buttonRadius)))),
  );
}

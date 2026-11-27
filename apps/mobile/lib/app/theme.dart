import 'package:flutter/material.dart';

/// Colours from the design canvas (Daftar App Screens).
abstract final class Palette {
  static const teal = Color(0xFF0B6157);
  static const tealSoft = Color(0xFFE3F0EC);
  static const ground = Color(0xFFF4F6F5);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF14201E);
  static const muted = Color(0xFF56635F);
  static const line = Color(0xFFDCE3E0);
  static const red = Color(0xFFA1271D);
  static const redSoft = Color(0xFFFBE4E1);
  static const amber = Color(0xFF7A4A00);
  static const amberSoft = Color(0xFFFBEFD9);
  static const green = Color(0xFF1E6B3A);
  static const greenSoft = Color(0xFFE2F2E6);
  static const grey = Color(0xFF3E4A47);
  static const greySoft = Color(0xFFE8ECEA);
}

ThemeData daftarTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.teal,
    primary: Palette.teal,
    surface: Palette.surface,
    error: Palette.red,
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.ground,
    // IBM Plex Sans Arabic is bundled in D-058; until then the platform font is used.
    fontFamilyFallback: const ['IBM Plex Sans Arabic', 'Roboto', 'Arial'],
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.ground,
      foregroundColor: Palette.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: Palette.ink,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    cardTheme: CardThemeData(
      color: Palette.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Palette.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

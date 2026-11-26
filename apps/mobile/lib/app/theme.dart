import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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

/// Bundled in assets/fonts. Theme text styles name it explicitly: a style without a family
/// (buttons, app bar titles) would otherwise fall back to the platform font.
const plexFont = 'IBM Plex Sans Arabic';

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
    // Bundled (assets/fonts): one family for Arabic and Latin, as in the design.
    fontFamily: plexFont,
    fontFamilyFallback: const ['Roboto', 'Arial'],
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Palette.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Palette.tealSoft,
      height: 68,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: plexFont,
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
          color: states.contains(WidgetState.selected)
              ? Palette.teal
              : Palette.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? Palette.teal
              : Palette.muted,
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Palette.teal,
      foregroundColor: Colors.white,
      shape: CircleBorder(),
      elevation: 2,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, space: 1),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Palette.teal,
        textStyle: const TextStyle(
          fontFamily: plexFont,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.ground,
      foregroundColor: Palette.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: plexFont,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: Palette.ink,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: plexFont,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          fontFamily: plexFont,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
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
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Palette.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Palette.teal, width: 2),
      ),
    ),
  );
}

/// The app mark (tool/make_brand.py draws the same shapes for the icon and splash).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/brand/mark.svg',
    width: size,
    height: size,
    semanticsLabel: 'Daftar',
  );
}

/// "Daftar دفتر" with the mark, as in the design's header.
class BrandTitle extends StatelessWidget {
  const BrandTitle({super.key, this.large = false});
  final bool large;

  // Shrinks rather than overflows on narrow screens or large text settings.
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: AlignmentDirectional.centerStart,
    child: _row(),
  );

  Widget _row() => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      BrandMark(size: large ? 44 : 30),
      SizedBox(width: large ? 12 : 10),
      Text(
        'Daftar',
        style: TextStyle(
          fontSize: large ? 32 : 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: Palette.ink,
        ),
      ),
      const SizedBox(width: 8),
      Text(
        'دفتر',
        style: TextStyle(
          fontSize: large ? 26 : 18,
          fontWeight: FontWeight.w600,
          color: Palette.teal,
        ),
      ),
    ],
  );
}

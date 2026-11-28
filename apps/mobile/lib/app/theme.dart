import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_svg/flutter_svg.dart';

import '../widgets/text.dart';

/// Navy and desert gold (chosen 27 Nov). Every text pair below is at least 4.5:1 contrast.
abstract final class Palette {
  static const primary = Color(
    0xFF14284B,
  ); // deep navy: header card, buttons, selection
  static const primarySoft = Color(0xFFE6EAF2);
  static const gold = Color(
    0xFFC8A24A,
  ); // desert gold: highlights, the icon's badge
  static const goldLight = Color(0xFFD9B65E); // labels on navy
  static const goldSoft = Color(0xFFF6EDD6);
  static const goldText = Color(0xFF8C6A1C); // gold that reads on white
  static const ground = Color(0xFFF6F2EA); // warm sand
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1A1F2B);
  static const muted = Color(0xFF5E6472);
  static const line = Color(0xFFE3DCCD);
  static const red = Color(0xFFB4232C);
  static const redSoft = Color(0xFFFBE4E3);
  static const amber = Color(0xFF8A5300);
  static const amberSoft = Color(0xFFFBEFD9);
  static const green = Color(0xFF1E7A46);
  static const greenSoft = Color(0xFFE3F3E8);
  static const grey = Color(0xFF3F4654);
  static const greySoft = Color(0xFFECE8DF);
}

/// Bundled in assets/fonts. Theme text styles name it explicitly: a style without a family
/// (buttons, app bar titles) would otherwise fall back to the platform font.
const plexFont = 'IBM Plex Sans Arabic';

ThemeData daftarTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.primary,
    primary: Palette.primary,
    secondary: Palette.gold,
    onSecondary: Palette.primary,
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
      indicatorColor: Palette.goldSoft,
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
              ? Palette.primary
              : Palette.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? Palette.primary
              : Palette.muted,
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: Palette.gold,
      foregroundColor: Palette.primary,
      shape: CircleBorder(),
      elevation: 3,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, space: 1),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Palette.primary,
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
        // Material's 24 each side leaves narrow buttons no room ("Appr/ove" on the phone).
        padding: const EdgeInsets.symmetric(horizontal: 10),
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
        padding: const EdgeInsets.symmetric(horizontal: 10),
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
      elevation: 1.5,
      shadowColor: const Color(0x2214284B),
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
        borderSide: const BorderSide(color: Palette.primary, width: 2),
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
          color: Palette.primary,
        ),
      ),
    ],
  );
}

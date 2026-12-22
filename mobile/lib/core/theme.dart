import 'package:flutter/material.dart';

import 'constants.dart';

/// Adaptive matte obsidian theme definitions inspired by flagship dark
/// biometric dashboards and atmospheric weather apps.
class EchoTheme {
  const EchoTheme._();

  // Shared semantic colors
  static const Color obsidianBg = Color(0xFF050608);
  static const Color obsidianCard = Color(0xFF0E0F12);
  static const Color obsidianBorder = Color(0xFF23252A);

  static const Color calmPrimary = Color(0xFF38BDF8);
  static const Color stormAmber = Color(0xFFF59E0B);
  static const Color stormAlert = Color(0xFFEF4444);

  static const Color oledBlack = Color(0xFF000000);
  static const Color oledCard = Color(0xFF0A0A0C);
  static const Color oledBorder = Color(0xFF242428);
  static const Color sosRed = Color(0xFFFF2D2D);
  static const Color safeGreen = Color(0xFF22C55E);

  static const Color tacticalBg = Color(0xFF07090C);
  static const Color tacticalSurface = Color(0xFF101318);
  static const Color tacticalBorder = Color(0xFF232830);
  static const Color tacticalCyan = Color(0xFF38BDF8);
  static const Color tacticalAmber = Color(0xFFFBBF24);

  static ThemeData forState(AppMode mode, UserRole role) {
    if (role == UserRole.rescuer) return rescuerTheme;
    return switch (mode) {
      AppMode.calm => calmTheme,
      AppMode.storm => stormTheme,
      AppMode.disaster => disasterTheme,
    };
  }

  static final ThemeData calmTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: obsidianBg,
    colorScheme: const ColorScheme.dark(
      primary: calmPrimary,
      secondary: Color(0xFF34D399),
      surface: obsidianCard,
      onSurface: Colors.white,
    ),
    cardTheme: CardThemeData(
      color: obsidianCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: obsidianBorder),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF08090C),
      indicatorColor: Colors.white.withValues(alpha: 0.1),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ),
  );

  static final ThemeData stormTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: obsidianBg,
    colorScheme: const ColorScheme.dark(
      primary: stormAmber,
      secondary: stormAlert,
      surface: obsidianCard,
      onSurface: Colors.white,
      error: stormAlert,
    ),
    cardTheme: CardThemeData(
      color: obsidianCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: obsidianBorder),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF08090C),
      indicatorColor: stormAmber.withValues(alpha: 0.2),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ),
  );

  static final ThemeData disasterTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: oledBlack,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    colorScheme: const ColorScheme.dark(
      primary: sosRed,
      secondary: stormAmber,
      surface: oledCard,
      onSurface: Colors.white,
      error: sosRed,
    ),
    cardTheme: CardThemeData(
      color: oledCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: oledBorder),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: oledBlack,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: oledBlack,
      indicatorColor: Color(0xFF260A0A),
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    ),
  );

  static final ThemeData rescuerTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: tacticalBg,
    colorScheme: const ColorScheme.dark(
      primary: tacticalCyan,
      secondary: tacticalAmber,
      surface: tacticalSurface,
      onSurface: Colors.white,
      error: stormAlert,
    ),
    cardTheme: CardThemeData(
      color: tacticalSurface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: tacticalBorder),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: tacticalBg,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF0A0D11),
      indicatorColor: tacticalCyan.withValues(alpha: 0.18),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    ),
  );
}

import 'package:flutter/material.dart';

const violet = Color(0xFF6053E5);
const ink = Color(0xFF1C1C39);
const lemon = Color(0xFFE0F78B);

ThemeData campusTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? const Color(0xFF222336) : Colors.white;
  final background = dark ? const Color(0xFF131422) : const Color(0xFFF4F5FA);
  final colors = ColorScheme.fromSeed(seedColor: violet, brightness: brightness)
      .copyWith(
        primary: dark ? const Color(0xFFBEB7FF) : violet,
        surface: surface,
        onSurface: dark ? Colors.white : ink,
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 16,
      titleTextStyle: TextStyle(
        fontFamily: "Roboto",
        fontSize: 21,
        color: colors.onSurface,
        letterSpacing: -0.6,
        fontWeight: FontWeight.w800,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
}

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

abstract final class AppTheme {
  static ThemeData get lightTheme {
    const indigo = Color(0xFF3949AB);
    const ink = Color(0xFF19243B);
    const rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
    );
    const fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(12)),
      borderSide: BorderSide(color: Color(0xFF8793A8)),
    );
    final colors = ColorScheme.fromSeed(seedColor: indigo).copyWith(
      primary: indigo,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
      error: const Color(0xFFB42318),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colors,
      scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      appBarTheme: const AppBarTheme(
        backgroundColor: indigo,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 1,
        shadowColor: Color(0x3319243B),
        shape: rounded,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: rounded,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFD),
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(
          borderSide: const BorderSide(color: indigo, width: 2),
        ),
        errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.error),
        ),
        focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: colors.error, width: 2),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: indigo,
        foregroundColor: Colors.white,
        shape: rounded,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        shape: rounded,
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: Color(0xFFEEF1FF),
        labelStyle: TextStyle(color: indigo, fontWeight: FontWeight.w600),
        iconTheme: IconThemeData(color: indigo),
        side: BorderSide.none,
        shape: StadiumBorder(),
      ),
    );
  }
}

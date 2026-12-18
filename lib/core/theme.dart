import 'package:flutter/material.dart';

class AppTheme {
  
  static const _semilla = Color(0xFF1565C0);

  static ThemeData claro() => _base(Brightness.light);
  static ThemeData oscuro() => _base(Brightness.dark);

  static ThemeData _base(Brightness brillo) {
    final esquema = ColorScheme.fromSeed(seedColor: _semilla, brightness: brillo);
    final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    const texto = TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), textStyle: texto, shape: forma),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56), textStyle: texto, shape: forma),
      ),
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    );
  }
}
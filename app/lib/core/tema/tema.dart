// Tema Material 3 de la app.
// Capa: core/tema; usado por MaterialApp.

import 'package:flutter/material.dart';
import 'tokens.dart';

/// Construye el tema de la aplicación. Usado por App principal.
ThemeData construirTema({required bool esEscritorio}) {
  final base = esEscritorio ? tamano14 : tamano16;
  final esquema = ColorScheme.fromSeed(
    seedColor: colorPrimario,
    primary: colorPrimario,
    surface: colorSuperficie,
    error: colorError,
    brightness: Brightness.light,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: fuenteBase,
    colorScheme: esquema,
    scaffoldBackgroundColor: colorFondoPagina,
    textTheme: TextTheme(
      bodySmall: const TextStyle(
        fontSize: tamano12,
        color: colorTextoSecundario,
      ),
      bodyMedium: TextStyle(
        fontSize: base,
        color: colorTexto,
        fontWeight: FontWeight.w400,
      ),
      titleMedium: const TextStyle(
        fontSize: tamano16,
        fontWeight: FontWeight.w500,
        color: colorTexto,
      ),
      titleLarge: const TextStyle(
        fontSize: tamano20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: colorTexto,
      ),
      headlineSmall: const TextStyle(
        fontSize: tamano24,
        fontWeight: FontWeight.w600,
        color: colorTexto,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorSuperficie,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radioControl),
        borderSide: const BorderSide(color: colorBorde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radioControl),
        borderSide: const BorderSide(color: colorBorde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radioControl),
        borderSide: const BorderSide(color: colorPrimario),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radioControl),
        borderSide: const BorderSide(color: colorError),
      ),
      labelStyle: const TextStyle(color: colorTextoSecundario),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colorPrimario,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioControl),
          side: const BorderSide(color: colorPrimario),
        ),
        textStyle: const TextStyle(
          fontSize: tamano14,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colorTexto,
        backgroundColor: colorSuperficie,
        side: const BorderSide(color: colorBorde),
        minimumSize: const Size.fromHeight(44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioControl),
        ),
        textStyle: const TextStyle(
          fontSize: tamano14,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: colorSuperficie,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radioTarjeta),
        side: const BorderSide(color: colorBorde),
      ),
    ),
  );
}

// Tema Material 3 de la app (Android y Windows).
// Capa: core/tema; usado por MaterialApp.

import 'package:flutter/material.dart';
import 'tokens.dart';

/// Escala tipográfica con Inter: títulos más firmes y con poco espacio entre letras,
/// cuerpo con más interlineado para leer cómodo en el celular.
TextTheme _textos(double base) => TextTheme(
  headlineMedium: const TextStyle(
    fontSize: tamano30,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
    height: 1.2,
    color: colorTexto,
  ),
  headlineSmall: const TextStyle(
    fontSize: tamano24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
    height: 1.25,
    color: colorTexto,
  ),
  titleLarge: const TextStyle(
    fontSize: tamano20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    height: 1.3,
    color: colorTexto,
  ),
  titleMedium: const TextStyle(
    fontSize: tamano16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 1.35,
    color: colorTexto,
  ),
  titleSmall: const TextStyle(
    fontSize: tamano14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    color: colorTexto,
  ),
  bodyLarge: TextStyle(fontSize: base, height: 1.5, color: colorTexto),
  bodyMedium: TextStyle(fontSize: base, height: 1.5, color: colorTexto),
  bodySmall: const TextStyle(
    fontSize: tamano12,
    height: 1.45,
    color: colorTextoSecundario,
  ),
  labelLarge: const TextStyle(
    fontSize: tamano14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.1,
  ),
  labelMedium: const TextStyle(
    fontSize: tamano12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  ),
);

OutlineInputBorder _borde(Color color) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(radioControl),
  borderSide: BorderSide(color: color),
);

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
  final textos = _textos(base);
  const formaControl = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(radioControl)),
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: fuenteBase,
    colorScheme: esquema,
    scaffoldBackgroundColor: colorFondoPagina,
    textTheme: textos,
    // Transición suave entre pantallas (aparece y se desliza un poco).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: colorSuperficie,
      foregroundColor: colorTexto,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      shadowColor: colorBorde,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: fuenteBase,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: colorTexto,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorSuperficie,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: _borde(colorBorde),
      enabledBorder: _borde(colorBorde),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radioControl),
        borderSide: const BorderSide(color: colorPrimario, width: 1.5),
      ),
      errorBorder: _borde(colorError),
      labelStyle: const TextStyle(color: colorTextoSecundario),
      floatingLabelStyle: const TextStyle(
        color: colorPrimario,
        fontWeight: FontWeight.w500,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colorPrimario,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size.fromHeight(48),
        shape: formaControl,
        textStyle: textos.labelLarge,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: formaControl,
        textStyle: textos.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colorTexto,
        backgroundColor: colorSuperficie,
        side: const BorderSide(color: colorBorde),
        minimumSize: const Size(64, 44),
        shape: formaControl,
        textStyle: textos.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: formaControl,
        textStyle: textos.labelLarge,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: colorPrimarioSuave,
        selectedForegroundColor: colorPrimario,
        side: const BorderSide(color: colorBorde),
        textStyle: textos.labelLarge,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: colorPrimario,
      foregroundColor: Colors.white,
      elevation: 2,
      highlightElevation: 4,
      extendedTextStyle: TextStyle(
        fontFamily: fuenteBase,
        fontSize: tamano14,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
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
    listTileTheme: ListTileThemeData(
      titleTextStyle: textos.titleSmall,
      subtitleTextStyle: textos.bodySmall,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colorSuperficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: textos.titleLarge,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: colorTexto,
      contentTextStyle: const TextStyle(
        fontFamily: fuenteBase,
        fontSize: tamano14,
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radioControl),
      ),
    ),
    dividerTheme: const DividerThemeData(color: colorBorde, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: colorPrimario,
    ),
  );
}

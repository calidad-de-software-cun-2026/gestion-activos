// Punto de entrada de la app Flutter.
// Capa: bootstrap; inicializa Supabase, tema y router.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/entorno.dart';
import 'core/router/app_router.dart';
import 'core/tema/tema.dart';

/// Inicializa dependencias y ejecuta la app. Usado por runtime Flutter.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl.isEmpty ? 'https://placeholder.supabase.co' : supabaseUrl,
    publishableKey: supabasePublishableKey.isEmpty
        ? 'publishable-placeholder'
        : supabasePublishableKey,
  );
  runApp(const ProviderScope(child: AppGestionActivos()));
}

/// Widget raíz de la aplicación. Usado en main.
class AppGestionActivos extends ConsumerWidget {
  /// Crea la app raíz. Usado por runApp.
  const AppGestionActivos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final ancho = MediaQuery.of(context).size.width;
    final esEscritorio = ancho >= 700;
    return MaterialApp.router(
      title: 'Gestión de Activos',
      debugShowCheckedModeBanner: false,
      theme: construirTema(esEscritorio: esEscritorio),
      routerConfig: router,
      // Android 15+ dibuja la app detrás de la barra de navegación del sistema.
      // Se reserva ese espacio abajo y a los lados para todas las pantallas y diálogos;
      // arriba lo resuelve cada AppBar.
      builder: (context, child) => ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: SafeArea(top: false, child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

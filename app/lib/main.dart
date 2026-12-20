// Punto de entrada de la app Flutter.
// Capa: bootstrap; inicializa Supabase, tema y router.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/entorno.dart';
import 'core/router/app_router.dart';
import 'core/tema/tema.dart';
import 'features/notificaciones/presentation/avisos_ticket.dart';

/// Guarda la sesión de Supabase cifrada (Keychain en iOS, Keystore en Android).
///
/// Implementa la interfaz [LocalStorage] de supabase_flutter 2.18.3, que además
/// de los métodos de lectura/escritura requiere [hasAccessToken].
class SecureLocalStorage extends LocalStorage {
  /// Crea el almacenamiento seguro de la sesión.
  const SecureLocalStorage();

  static const _almacenamiento = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _clave = 'supabase.auth.token';

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async =>
      (await _almacenamiento.read(key: _clave)) != null;

  @override
  Future<String?> accessToken() => _almacenamiento.read(key: _clave);

  @override
  Future<void> removePersistedSession() =>
      _almacenamiento.delete(key: _clave);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _almacenamiento.write(key: _clave, value: persistSessionString);
}

/// Inicializa dependencias y ejecuta la app. Usado por runtime Flutter.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  validarEntorno();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
    authOptions: const FlutterAuthClientOptions(
      localStorage: SecureLocalStorage(),
    ),
  );
  runApp(const ProviderScope(child: AppGestionActivos()));
}

/// Widget raíz de la aplicación. Usado en main.
class AppGestionActivos extends ConsumerWidget {
  /// Crea la app raíz. Usado por runApp.
  const AppGestionActivos({super.key});

  static final _mensajero = GlobalKey<ScaffoldMessengerState>();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final ancho = MediaQuery.of(context).size.width;
    final esEscritorio = ancho >= 700;

    // Aviso en pantalla cuando el admin asigna un ticket al técnico.
    ref.listen<AsyncValue<AvisoTicket>>(avisosTicketProvider, (_, siguiente) {
      if (siguiente case AsyncData(:final value)) {
        final mensajero = _mensajero.currentState;
        if (mensajero == null) return;
        final texto = value.descripcion.trim();
        final corto = texto.length > 60
            ? '${texto.substring(0, 60)}...'
            : texto;
        mensajero
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                corto.isEmpty
                    ? 'Tienes un nuevo ticket asignado'
                    : 'Nuevo ticket asignado: $corto',
              ),
              duration: const Duration(seconds: 6),
              action: SnackBarAction(
                label: 'Ver',
                onPressed: () =>
                    router.go('/tecnico/tickets/${value.ticketId}'),
              ),
            ),
          );
      }
    });

    return MaterialApp.router(
      title: 'Gestión de Activos',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _mensajero,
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

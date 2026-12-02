// Configuración de GoRouter de la app.
// Capa: core/router; usada por App principal.

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/inicio_admin_pantalla.dart';
import '../../features/auth/presentation/login_pantalla.dart';
import '../../features/auth/presentation/sesion_provider.dart';
import '../../features/auth/presentation/sin_acceso_pantalla.dart';
import '../../features/empleado/presentation/inicio_empleado_pantalla.dart';
import '../../features/tecnico/presentation/inicio_tecnico_pantalla.dart';
import 'redireccion.dart';

/// Indica si la ejecución es escritorio. Usado por redirección (RF-01).
bool esPlataformaEscritorio() {
  if (kIsWeb) return false;
  return Platform.isWindows || Platform.isLinux || Platform.isMacOS;
}

/// Provider del router único. Usado por MaterialApp.router.
final appRouterProvider = Provider<GoRouter>((ref) {
  final notificador = ref.watch(sesionCambioProvider);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: notificador,
    redirect: (context, state) {
      final sesion = ref.read(sesionControllerProvider);
      return calcularRedireccion(
        perfil: sesion.perfil,
        sesionActiva: sesion.sesion != null,
        ubicacion: state.matchedLocation,
        esEscritorio: esPlataformaEscritorio(),
        cargando: sesion.cargando,
      );
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPantalla(),
      ),
      GoRoute(
        path: '/sin-acceso',
        builder: (context, state) => const SinAccesoPantalla(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const InicioAdminPantalla(),
      ),
      GoRoute(
        path: '/tecnico',
        builder: (context, state) => const InicioTecnicoPantalla(),
      ),
      GoRoute(
        path: '/empleado',
        builder: (context, state) => const InicioEmpleadoPantalla(),
      ),
    ],
  );
});

// Configuración de GoRouter de la app. Capa: core/router (RF-01).
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/inicio_admin_pantalla.dart';
import '../../features/auth/presentation/login_pantalla.dart';
import '../../features/auth/presentation/sesion_provider.dart';
import '../../features/auth/presentation/sin_acceso_pantalla.dart';
import '../../features/equipos/presentation/equipo_detalle_pantalla.dart';
import '../../features/equipos/presentation/equipos_admin_pantalla.dart';
import '../../features/empleado/presentation/inicio_empleado_pantalla.dart';
import '../../features/tecnico/presentation/inicio_tecnico_pantalla.dart';
import '../../features/usuarios/presentation/usuarios_pantalla.dart';
import 'redireccion.dart';

bool esPlataformaEscritorio() {
  if (kIsWeb) return false;
  return Platform.isWindows || Platform.isLinux || Platform.isMacOS;
}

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
      ShellRoute(
        builder: (context, state, child) {
          final loc = state.matchedLocation;
          final idx = loc.startsWith('/admin/equipos')
              ? 1
              : loc.startsWith('/admin/usuarios')
              ? 2
              : 0;
          return LayoutAdminEscritorio(
            indice: idx,
            alSeleccionar: (i) => context.go(
              i == 1
                  ? '/admin/equipos'
                  : i == 2
                  ? '/admin/usuarios'
                  : '/admin',
            ),
            child: child,
          );
        },
        routes: [
          GoRoute(
            path: '/admin',
            builder: (context, state) => const InicioAdminPantalla(),
          ),
          GoRoute(
            path: '/admin/equipos',
            builder: (context, state) => const EquiposAdminPantalla(),
          ),
          GoRoute(
            path: '/admin/equipos/:id',
            builder: (context, state) =>
                EquipoDetallePantalla(equipoId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/admin/usuarios',
            builder: (context, state) => const UsuariosPantalla(),
          ),
        ],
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

// Configuración de GoRouter de la app. Capa: core/router (RF-01).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/inicio_admin_pantalla.dart';
import '../../features/auth/presentation/cambiar_contrasena_pantalla.dart';
import '../../features/auth/presentation/login_pantalla.dart';
import '../../features/auth/presentation/sesion_provider.dart';
import '../../features/auth/presentation/sin_acceso_pantalla.dart';
import '../../features/equipos/presentation/equipo_detalle_pantalla.dart';
import '../../features/equipos/domain/equipo.dart';
import '../../features/equipos/presentation/equipos_admin_pantalla.dart';
import '../../features/equipos/presentation/escanear_qr_pantalla.dart';
import '../../features/mantenimientos/domain/mantenimiento.dart';
import '../../features/mantenimientos/presentation/pantallas_mantenimiento.dart';
import '../../features/empleado/presentation/inicio_empleado_pantalla.dart';
import '../../features/tecnico/presentation/inicio_tecnico_pantalla.dart';
import '../../features/tickets/presentation/admin_ticket_detalle_pantalla.dart';
import '../../features/tickets/presentation/admin_tickets_pantalla.dart';
import '../../features/tickets/presentation/empleado_ticket_detalle_pantalla.dart';
import '../../features/tickets/presentation/reportar_ticket_pantalla.dart';
import '../../features/tickets/presentation/tecnico_ticket_detalle_pantalla.dart';
import '../../features/usuarios/presentation/usuarios_pantalla.dart';
import 'redireccion.dart';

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
        cargando: sesion.cargando,
        debeCambiarContrasena: sesion.perfil?.debeCambiarContrasena ?? false,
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
        path: '/cambiar-contrasena',
        builder: (context, state) => const CambiarContrasenaPantalla(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          final loc = state.matchedLocation;
          const secciones = [
            '/admin',
            '/admin/equipos',
            '/admin/usuarios',
            '/admin/tickets',
          ];
          final idx = secciones.lastIndexWhere((s) => loc.startsWith(s));
          return LayoutAdminEscritorio(
            indice: idx < 0 ? 0 : idx,
            alSeleccionar: (i) => context.go(secciones[i]),
            enDetalle: idx > 0 && loc != secciones[idx],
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
          GoRoute(
            path: '/admin/tickets',
            builder: (context, state) => const AdminTicketsPantalla(),
          ),
          GoRoute(
            path: '/admin/tickets/:id',
            builder: (context, state) => AdminTicketDetallePantalla(
              ticketId: state.pathParameters['id']!,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/tecnico',
        builder: (context, state) => const InicioTecnicoPantalla(),
      ),
      GoRoute(
        path: '/tecnico/tickets/:id',
        builder: (context, state) =>
            TecnicoTicketDetallePantalla(ticketId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/tecnico/escanear',
        builder: (context, state) => EscanearQrPantalla(
          alEncontrar: (c, e) =>
              c.pushReplacement('/tecnico/equipos/${e.id}/mantenimiento'),
        ),
      ),
      GoRoute(
        path: '/tecnico/equipos/:id/mantenimiento',
        // ?tipo=correctivo cuando se abre desde un ticket.
        builder: (context, state) => RegistrarMantenimientoPantalla(
          equipoId: state.pathParameters['id']!,
          tipoInicial: tipoMantenimientoDesdeTexto(
            state.uri.queryParameters['tipo'] ?? 'preventivo',
          ),
        ),
      ),
      GoRoute(
        path: '/tecnico/equipos/:id/historial',
        builder: (context, state) =>
            HistorialEquipoPantalla(equipoId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/empleado',
        builder: (context, state) => const InicioEmpleadoPantalla(),
      ),
      GoRoute(
        path: '/empleado/escanear',
        builder: (context, state) => EscanearQrPantalla(
          alEncontrar: (c, e) =>
              c.pushReplacement('/empleado/reportar', extra: e),
          alternativa: (
            texto: 'Elegir de mis equipos',
            alPresionar: () => context.go('/empleado'),
          ),
        ),
      ),
      GoRoute(
        path: '/empleado/reportar',
        // El equipo llega en `extra`; sin él (p. ej. tras reiniciar) se vuelve al inicio.
        redirect: (context, state) =>
            state.extra is Equipo ? null : '/empleado',
        builder: (context, state) =>
            ReportarTicketPantalla(equipo: state.extra! as Equipo),
      ),
      GoRoute(
        path: '/empleado/equipos/:id/historial',
        builder: (context, state) => HistorialEquipoPantalla(
          equipoId: state.pathParameters['id']!,
          alTocarTicket: (c, id) => c.push('/empleado/tickets/$id'),
        ),
      ),
      GoRoute(
        path: '/empleado/tickets/:id',
        builder: (context, state) => EmpleadoTicketDetallePantalla(
          ticketId: state.pathParameters['id']!,
        ),
      ),
    ],
  );
});

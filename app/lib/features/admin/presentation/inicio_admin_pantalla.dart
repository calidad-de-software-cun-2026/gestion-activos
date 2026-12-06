// Layout admin escritorio con NavigationRail. Capa: features/admin/presentation (RF-01).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/encabezado_inicio.dart';
import 'menu_lateral_admin.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../reportes/presentation/dashboard_reportes.dart';
import '../../tickets/domain/ticket.dart';
import '../../tickets/presentation/tickets_providers.dart';

/// Shell de escritorio para admin. Usado por rutas /admin/*.
class LayoutAdminEscritorio extends ConsumerWidget {
  final Widget child;
  final int indice;
  final ValueChanged<int> alSeleccionar;
  const LayoutAdminEscritorio({
    super.key,
    required this.child,
    required this.indice,
    required this.alSeleccionar,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    // Tickets abiertos sin técnico (se actualiza por Realtime).
    final sinAsignar =
        ref
            .watch(ticketsAdminProvider)
            .value
            ?.where((t) => t.estado == EstadoTicket.abierto)
            .length ??
        0;
    return Scaffold(
      body: Row(
        children: [
          Container(
            width: 240,
            decoration: const BoxDecoration(
              color: colorSuperficie,
              border: Border(right: BorderSide(color: colorBorde)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MarcaApp(),
                const Padding(
                  padding: EdgeInsets.fromLTRB(
                    espacio24,
                    espacio8,
                    espacio24,
                    espacio8,
                  ),
                  child: Text(
                    'MENÚ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: colorTextoSecundario,
                    ),
                  ),
                ),
                ItemMenuLateral(
                  icono: Icons.dashboard_outlined,
                  etiqueta: 'Inicio',
                  activo: indice == 0,
                  onTap: () => alSeleccionar(0),
                ),
                ItemMenuLateral(
                  icono: Icons.computer_outlined,
                  etiqueta: 'Equipos',
                  activo: indice == 1,
                  onTap: () => alSeleccionar(1),
                ),
                ItemMenuLateral(
                  icono: Icons.people_outline,
                  etiqueta: 'Usuarios',
                  activo: indice == 2,
                  onTap: () => alSeleccionar(2),
                ),
                ItemMenuLateral(
                  icono: Icons.confirmation_number_outlined,
                  etiqueta: 'Tickets',
                  activo: indice == 3,
                  contador: sinAsignar,
                  onTap: () => alSeleccionar(3),
                ),
                const Spacer(),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(espacio16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: colorPrimarioSuave,
                            child: Text(
                              iniciales(perfil?.nombre ?? ''),
                              style: const TextStyle(
                                color: colorPrimario,
                                fontSize: tamano12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: espacio12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  perfil?.nombre ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: tamano14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Text(
                                  'Administrador',
                                  style: TextStyle(
                                    fontSize: tamano12,
                                    color: colorTextoSecundario,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: espacio12),
                      OutlinedButton.icon(
                        onPressed: () => ref
                            .read(sesionControllerProvider.notifier)
                            .cerrarSesion(),
                        icon: const Icon(Icons.logout_rounded, size: 16),
                        label: const Text('Cerrar sesión'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// Inicio admin con el dashboard de reportes (RF-11). Usado en /admin.
class InicioAdminPantalla extends ConsumerWidget {
  const InicioAdminPantalla({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(espacio24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hola, ${perfil?.nombre ?? ''}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: espacio4),
          const Text(
            'Este es el resumen de tickets, equipos y mantenimientos.',
            style: TextStyle(color: colorTextoSecundario),
          ),
          const SizedBox(height: espacio32),
          const DashboardReportes(),
        ],
      ),
    );
  }
}

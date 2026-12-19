// Layout del admin: menú lateral en escritorio y menú inferior en el celular.
// Capa: features/admin/presentation (RF-01).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/encabezado_inicio.dart';
import '../../../shared/widgets/responsivo.dart';
import 'menu_lateral_admin.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../reportes/presentation/dashboard_reportes.dart';
import '../../tickets/domain/ticket.dart';
import '../../tickets/presentation/tickets_providers.dart';

/// Shell del admin. Usado por rutas /admin/*.
class LayoutAdminEscritorio extends ConsumerWidget {
  final Widget child;
  final int indice;
  final ValueChanged<int> alSeleccionar;

  /// true en un detalle (p. ej. /admin/equipos/:id): "atrás" vuelve a la lista.
  final bool enDetalle;
  const LayoutAdminEscritorio({
    super.key,
    required this.child,
    required this.indice,
    required this.alSeleccionar,
    this.enDetalle = false,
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
    if (esAngosto(context)) {
      // Botón "atrás" de Android: detalle → lista → Inicio → salir de la app.
      return PopScope(
        canPop: indice == 0 && !enDetalle,
        onPopInvokedWithResult: (salio, _) {
          if (!salio) alSeleccionar(enDetalle ? indice : 0);
        },
        child: Scaffold(
          appBar: barraDeInicio(
            nombre: perfil?.nombre ?? '',
            rol: 'Administrador',
            alSalir: () =>
                ref.read(sesionControllerProvider.notifier).cerrarSesion(),
          ),
          body: child,
          bottomNavigationBar: NavigationBar(
            selectedIndex: indice,
            onDestinationSelected: alSeleccionar,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Inicio',
              ),
              const NavigationDestination(
                icon: Icon(Icons.computer_outlined),
                selectedIcon: Icon(Icons.computer),
                label: 'Equipos',
              ),
              const NavigationDestination(
                icon: Icon(Icons.people_outline),
                selectedIcon: Icon(Icons.people),
                label: 'Usuarios',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: sinAsignar > 0,
                  label: Text('$sinAsignar'),
                  child: const Icon(Icons.confirmation_number_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: sinAsignar > 0,
                  label: Text('$sinAsignar'),
                  child: const Icon(Icons.confirmation_number),
                ),
                label: 'Tickets',
                tooltip: '$sinAsignar tickets sin asignar',
              ),
            ],
          ),
        ),
      );
    }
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
    final angosto = esAngosto(context);
    return SingleChildScrollView(
      padding: margenPantalla(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En el celular el saludo ya está en la barra de arriba.
          if (!angosto) ...[
            Text(
              'Hola, ${perfil?.nombre ?? ''}',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: espacio4),
          ],
          const Text(
            'Este es el resumen de tickets, equipos y mantenimientos.',
            style: TextStyle(color: colorTextoSecundario),
          ),
          SizedBox(height: angosto ? espacio24 : espacio32),
          const DashboardReportes(),
        ],
      ),
    );
  }
}

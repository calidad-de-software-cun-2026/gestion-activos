// Layout admin escritorio con NavigationRail. Capa: features/admin/presentation (RF-01).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tema/tokens.dart';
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
                const Padding(
                  padding: EdgeInsets.all(espacio24),
                  child: Text(
                    'Gestión de Activos',
                    style: TextStyle(
                      fontSize: tamano16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                _NavItem(
                  icono: Icons.dashboard_outlined,
                  etiqueta: 'Inicio',
                  activo: indice == 0,
                  onTap: () => alSeleccionar(0),
                ),
                _NavItem(
                  icono: Icons.computer_outlined,
                  etiqueta: 'Equipos',
                  activo: indice == 1,
                  onTap: () => alSeleccionar(1),
                ),
                _NavItem(
                  icono: Icons.people_outline,
                  etiqueta: 'Usuarios',
                  activo: indice == 2,
                  onTap: () => alSeleccionar(2),
                ),
                _NavItem(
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        perfil?.nombre ?? '',
                        style: const TextStyle(
                          fontSize: tamano14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Text(
                        'Administrador',
                        style: TextStyle(
                          fontSize: tamano12,
                          color: colorTextoSecundario,
                        ),
                      ),
                      const SizedBox(height: espacio12),
                      OutlinedButton.icon(
                        onPressed: () => ref
                            .read(sesionControllerProvider.notifier)
                            .cerrarSesion(),
                        icon: const Icon(Icons.logout, size: 16),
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

class _NavItem extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final bool activo;
  final VoidCallback onTap;
  final int contador;
  const _NavItem({
    required this.icono,
    required this.etiqueta,
    required this.activo,
    required this.onTap,
    this.contador = 0,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: espacio12, vertical: 2),
    child: Material(
      color: activo ? colorHoverFila : Colors.transparent,
      borderRadius: BorderRadius.circular(radioControl),
      child: InkWell(
        borderRadius: BorderRadius.circular(radioControl),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: espacio12,
            vertical: 10,
          ),
          child: Row(
            children: [
              Icon(
                icono,
                size: 18,
                color: activo ? colorTexto : colorTextoSecundario,
              ),
              const SizedBox(width: espacio12),
              Text(
                etiqueta,
                style: TextStyle(
                  fontSize: tamano14,
                  color: activo ? colorTexto : colorTextoSecundario,
                  fontWeight: activo ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
              if (contador > 0) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: espacio8),
                  decoration: BoxDecoration(
                    color: colorPrimario,
                    borderRadius: BorderRadius.circular(radioPildora),
                  ),
                  child: Text(
                    '$contador',
                    semanticsLabel: '$contador tickets sin asignar',
                    style: const TextStyle(
                      fontSize: tamano12,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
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
            style: const TextStyle(
              fontSize: tamano24,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: espacio8),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: espacio12,
              vertical: espacio4,
            ),
            decoration: BoxDecoration(
              color: colorPrimario.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(radioPildora),
            ),
            child: const Text(
              'Administrador',
              style: TextStyle(color: colorPrimario, fontSize: tamano12),
            ),
          ),
          const SizedBox(height: espacio24),
          const Text(
            'Usa el menú lateral para gestionar equipos, usuarios y tickets.',
            style: TextStyle(color: colorTextoSecundario),
          ),
          const SizedBox(height: espacio32),
          const DashboardReportes(),
        ],
      ),
    );
  }
}

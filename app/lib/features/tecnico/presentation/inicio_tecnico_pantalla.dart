// Inicio del técnico (Android y Windows): tickets y mantenimientos. Capa: features/tecnico (RF-07, RF-09).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/plataforma.dart';
import '../../../shared/widgets/encabezado_inicio.dart';
import '../../../shared/widgets/menu_acciones.dart';
import '../../../shared/widgets/menu_pestanas.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../mantenimientos/presentation/pantallas_mantenimiento.dart';
import '../../tickets/presentation/tickets_providers.dart';
import '../../tickets/presentation/widgets_ticket.dart';

/// Ruta `/tecnico`. Pestañas "Por atender", "Resueltos" (30 días) y "Mantenimientos";
/// se cambian tocando el menú o deslizando de lado.
/// El botón flotante abre el escáner para registrar un mantenimiento.
class InicioTecnicoPantalla extends ConsumerWidget {
  const InicioTecnicoPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: barraDeInicio(
          nombre: perfil?.nombre ?? '',
          rol: 'Técnico',
          alSalir: () =>
              ref.read(sesionControllerProvider.notifier).cerrarSesion(),
          bottom: const MenuPestanas(
            pestanas: [
              (icono: Icons.inbox_outlined, texto: 'Por atender'),
              (icono: Icons.task_alt_rounded, texto: 'Resueltos'),
              (icono: Icons.build_outlined, texto: 'Mantenimientos'),
            ],
          ),
        ),
        body: const TabBarView(
          physics: BouncingScrollPhysics(),
          children: [
            _ListaTecnico(resueltos: false),
            _ListaTecnico(resueltos: true),
            MisMantenimientos(),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/tecnico/escanear'),
          icon: Icon(
            esPlataformaEscritorio() ? Icons.search : Icons.qr_code_scanner,
          ),
          label: const Text('Registrar mantenimiento'),
        ),
      ),
    );
  }
}

class _ListaTecnico extends ConsumerWidget {
  final bool resueltos;
  const _ListaTecnico({required this.resueltos});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListaTickets(
      tickets: ref.watch(ticketsTecnicoProvider(resueltos)),
      textoVacio: resueltos
          ? 'No has resuelto tickets en los últimos 30 días'
          : 'No tienes tickets por atender',
      onRecargar: () => ref.refresh(ticketsTecnicoProvider(resueltos).future),
      onAbrir: (t) => context.push('/tecnico/tickets/${t.id}'),
      acciones: (t) => [
        AccionMenu(
          etiqueta: 'Ver ticket',
          icono: Icons.visibility_outlined,
          alElegir: () => context.push('/tecnico/tickets/${t.id}'),
        ),
        AccionMenu(
          etiqueta: 'Historial del equipo',
          icono: Icons.history,
          alElegir: () =>
              context.push('/tecnico/equipos/${t.equipoId}/historial'),
        ),
        AccionMenu(
          etiqueta: 'Registrar mantenimiento',
          icono: Icons.build_outlined,
          alElegir: () => context.push(
            '/tecnico/equipos/${t.equipoId}/mantenimiento?tipo=correctivo',
          ),
        ),
      ],
    );
  }
}

// Inicio del empleado (Android y Windows): Mis equipos y Mis tickets. Capa: features/empleado (RF-05, RF-10).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../../../core/plataforma.dart';
import '../../../shared/widgets/encabezado_inicio.dart';
import '../../../shared/widgets/menu_acciones.dart';
import '../../../shared/widgets/menu_pestanas.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../equipos/domain/equipo.dart';
import '../../tickets/presentation/tickets_providers.dart';
import '../../tickets/presentation/widgets_ticket.dart';

/// Ruta `/empleado`. Pestañas "Mis equipos" y "Mis tickets" (tocando o deslizando de lado).
/// El FAB "Reportar falla" abre el escáner.
class InicioEmpleadoPantalla extends ConsumerWidget {
  const InicioEmpleadoPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: barraDeInicio(
          nombre: perfil?.nombre ?? '',
          rol: 'Empleado',
          alSalir: () =>
              ref.read(sesionControllerProvider.notifier).cerrarSesion(),
          bottom: const MenuPestanas(
            pestanas: [
              (icono: Icons.computer_outlined, texto: 'Mis equipos'),
              (icono: Icons.confirmation_number_outlined, texto: 'Mis tickets'),
            ],
          ),
        ),
        body: const TabBarView(
          physics: BouncingScrollPhysics(),
          children: [_MisEquipos(), _MisTickets()],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/empleado/escanear'),
          icon: Icon(
            esPlataformaEscritorio() ? Icons.search : Icons.qr_code_scanner,
          ),
          label: const Text('Reportar falla'),
        ),
      ),
    );
  }
}

class _MisEquipos extends ConsumerWidget {
  const _MisEquipos();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final equipos = ref.watch(misEquiposProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(misEquiposProvider.future),
      child: equipos.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          children: [
            const SizedBox(height: 160),
            Center(
              child: Text(
                mensajeDeError(e),
                style: const TextStyle(color: colorError),
              ),
            ),
          ],
        ),
        data: (lista) => lista.isEmpty
            ? ListView(
                children: const [
                  SizedBox(height: 160),
                  Center(
                    child: Text(
                      'Aún no tienes equipos asignados',
                      style: TextStyle(color: colorTextoSecundario),
                    ),
                  ),
                ],
              )
            : ListView.separated(
                // Espacio final para que el FAB no tape el último botón.
                padding: const EdgeInsets.fromLTRB(
                  espacio16,
                  espacio16,
                  espacio16,
                  88,
                ),
                itemCount: lista.length,
                separatorBuilder: (_, _) => const SizedBox(height: espacio12),
                itemBuilder: (_, i) => _TarjetaEquipo(equipo: lista[i]),
              ),
      ),
    );
  }
}

class _TarjetaEquipo extends StatelessWidget {
  final Equipo equipo;
  const _TarjetaEquipo({required this.equipo});

  @override
  Widget build(BuildContext context) {
    final e = equipo;
    return Container(
      padding: const EdgeInsets.all(espacio16),
      decoration: BoxDecoration(
        color: colorSuperficie,
        border: Border.all(color: colorBorde),
        borderRadius: BorderRadius.circular(radioTarjeta),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  e.codigo,
                  style: const TextStyle(
                    fontSize: tamano16,
                    fontWeight: FontWeight.w600,
                    color: colorTexto,
                  ),
                ),
              ),
              EtiquetaEstado(estado: estadoEquipoATexto(e.estado)),
              MenuAcciones(
                nombre: e.codigo,
                acciones: [
                  AccionMenu(
                    etiqueta: 'Historial',
                    icono: Icons.history,
                    alElegir: () =>
                        context.push('/empleado/equipos/${e.id}/historial'),
                  ),
                  if (e.estado != EstadoEquipo.dadoDeBaja)
                    AccionMenu(
                      etiqueta: 'Reportar falla',
                      icono: Icons.report_problem_outlined,
                      alElegir: () =>
                          context.push('/empleado/reportar', extra: e),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: espacio8),
          Text(
            [e.tipo, e.marca, e.modelo].whereType<String>().join(' · '),
            style: const TextStyle(
              fontSize: tamano14,
              color: colorTextoSecundario,
            ),
          ),
          // La acción más usada queda a la vista además de estar en el menú.
          if (e.estado != EstadoEquipo.dadoDeBaja) ...[
            const SizedBox(height: espacio12),
            OutlinedButton.icon(
              onPressed: () => context.push('/empleado/reportar', extra: e),
              icon: const Icon(Icons.report_problem_outlined, size: 18),
              label: const Text('Reportar falla'),
            ),
          ],
        ],
      ),
    );
  }
}

class _MisTickets extends ConsumerWidget {
  const _MisTickets();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListaTickets(
      tickets: ref.watch(ticketsEmpleadoProvider),
      textoVacio: 'Aún no has reportado fallas',
      onRecargar: () => ref.refresh(ticketsEmpleadoProvider.future),
      onAbrir: (t) => context.push('/empleado/tickets/${t.id}'),
      acciones: (t) => [
        AccionMenu(
          etiqueta: 'Ver ticket',
          icono: Icons.visibility_outlined,
          alElegir: () => context.push('/empleado/tickets/${t.id}'),
        ),
        AccionMenu(
          etiqueta: 'Historial del equipo',
          icono: Icons.history,
          alElegir: () =>
              context.push('/empleado/equipos/${t.equipoId}/historial'),
        ),
      ],
    );
  }
}

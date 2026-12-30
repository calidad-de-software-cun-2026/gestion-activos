// Pantallas móviles de mantenimientos e historial. Capa: features/mantenimientos/presentation (RF-09, RF-10).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/menu_acciones.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../equipos/domain/equipo.dart';
import '../../tickets/presentation/tickets_providers.dart';
import '../domain/mantenimiento.dart';
import 'formulario_mantenimiento.dart';
import 'historial_equipo.dart';
import 'mantenimientos_providers.dart';

final _equipoProvider = FutureProvider.autoDispose.family<Equipo, String>(
  (ref, id) => ref.watch(equiposTicketsRepoProvider).obtener(id),
);

/// Rutas `/tecnico/equipos/:id/historial` y `/empleado/equipos/:id/historial`.
/// [alTocarTicket] null = los tickets no se abren (el técnico no ve tickets ajenos por RLS).
class HistorialEquipoPantalla extends ConsumerWidget {
  final String equipoId;
  final void Function(BuildContext context, String ticketId)? alTocarTicket;
  const HistorialEquipoPantalla({
    super.key,
    required this.equipoId,
    this.alTocarTicket,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final codigo = ref.watch(_equipoProvider(equipoId)).value?.codigo;
    return Scaffold(
      appBar: AppBar(title: Text('Historial ${codigo ?? 'del equipo'}')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(historialEquipoProvider(equipoId).future),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(espacio16),
          children: [
            HistorialEquipo(
              equipoId: equipoId,
              alTocarTicket: alTocarTicket == null
                  ? null
                  : (id) => alTocarTicket!(context, id),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ruta `/tecnico/equipos/:id/mantenimiento`. El técnico registra a su nombre.
/// `?tipo=correctivo` cuando viene desde un ticket.
class RegistrarMantenimientoPantalla extends ConsumerWidget {
  final String equipoId;
  final TipoMantenimiento tipoInicial;
  const RegistrarMantenimientoPantalla({
    super.key,
    required this.equipoId,
    this.tipoInicial = TipoMantenimiento.preventivo,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final equipo = ref.watch(_equipoProvider(equipoId));
    final miId = ref.watch(sesionControllerProvider).perfil?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar mantenimiento')),
      body: equipo.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            mensajeDeError(e),
            style: const TextStyle(color: colorError),
          ),
        ),
        data: (e) => ListView(
          padding: const EdgeInsets.all(espacio16),
          children: [
            Text(
              e.codigo,
              style: const TextStyle(
                fontSize: tamano20,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              [e.tipo, e.marca, e.modelo].whereType<String>().join(' · '),
              style: const TextStyle(color: colorTextoSecundario),
            ),
            const SizedBox(height: espacio24),
            FormularioMantenimiento(
              equipoId: e.id,
              tecnicoFijoId: miId,
              tipoInicial: tipoInicial,
              alGuardar: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Mantenimiento registrado')),
                );
                context.go('/tecnico');
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Pestaña "Mantenimientos" del técnico: los suyos de los últimos 30 días.
class MisMantenimientos extends ConsumerWidget {
  const MisMantenimientos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = ref.watch(misMantenimientosProvider);
    Widget mensaje(String texto, {Color color = colorTextoSecundario}) =>
        ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 160),
            Center(
              child: Text(texto, style: TextStyle(color: color)),
            ),
          ],
        );
    return RefreshIndicator(
      onRefresh: () => ref.refresh(misMantenimientosProvider.future),
      child: lista.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => mensaje(mensajeDeError(e), color: colorError),
        data: (items) => items.isEmpty
            ? mensaje('No has registrado mantenimientos en los últimos 30 días')
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                // Espacio final para que el botón flotante no tape la última fila.
                padding: const EdgeInsets.fromLTRB(
                  espacio16,
                  espacio16,
                  espacio16,
                  88,
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: espacio12),
                itemBuilder: (_, i) {
                  final m = items[i];
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      side: const BorderSide(color: colorBorde),
                      borderRadius: BorderRadius.circular(radioTarjeta),
                    ),
                    tileColor: colorSuperficie,
                    title: Text(
                      '${m.equipoCodigo ?? 'Equipo'} · ${m.tipo.etiqueta}',
                    ),
                    subtitle: Text(
                      [fechaDia(m.fecha), ?m.observaciones].join(' — '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    contentPadding: const EdgeInsets.only(
                      left: espacio16,
                      right: espacio8,
                    ),
                    trailing: MenuAcciones(
                      nombre:
                          'el mantenimiento de ${m.equipoCodigo ?? 'equipo'}',
                      acciones: [
                        AccionMenu(
                          etiqueta: 'Historial del equipo',
                          icono: Icons.history,
                          alElegir: () => context.push(
                            '/tecnico/equipos/${m.equipoId}/historial',
                          ),
                        ),
                        AccionMenu(
                          etiqueta: 'Registrar mantenimiento',
                          icono: Icons.build_outlined,
                          alElegir: () => context.push(
                            '/tecnico/equipos/${m.equipoId}/mantenimiento',
                          ),
                        ),
                      ],
                    ),
                    onTap: () => context.push(
                      '/tecnico/equipos/${m.equipoId}/historial',
                    ),
                  );
                },
              ),
      ),
    );
  }
}

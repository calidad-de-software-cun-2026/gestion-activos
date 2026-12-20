// Detalle del ticket para el admin en escritorio. Capa: features/tickets (RF-06/RF-08).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/responsivo.dart';
import '../domain/acciones_admin.dart';
import '../domain/ticket.dart';
import 'boton_asignar_auto.dart';
import 'fotos_ticket.dart';
import 'tickets_providers.dart';
import 'widgets_ticket.dart';

/// Ruta `/admin/tickets/:id`: mismas acciones que la web (accionesAdmin).
class AdminTicketDetallePantalla extends ConsumerWidget {
  final String ticketId;
  const AdminTicketDetallePantalla({super.key, required this.ticketId});

  Future<void> _ejecutar(
    BuildContext context,
    WidgetRef ref,
    Ticket t,
    AccionAdmin accion,
  ) async {
    final repo = ref.read(ticketsRepoProvider);
    final mensajero = ScaffoldMessenger.of(context);
    try {
      switch (accion) {
        case AccionAdmin.asignar:
        case AccionAdmin.reasignar:
          final tecnico = await showDialog<String>(
            context: context,
            builder: (_) => _DialogoTecnico(actualId: t.tecnicoId),
          );
          if (tecnico == null) return;
          await repo.asignar(t.id, tecnico);
          mensajero.showSnackBar(
            const SnackBar(content: Text('Técnico asignado')),
          );
        case AccionAdmin.descartar:
        case AccionAdmin.cerrar:
        case AccionAdmin.devolver:
          final (titulo, texto, destino) = switch (accion) {
            AccionAdmin.descartar => (
              'Descartar ticket',
              'El ticket se cerrará sin atender. No se puede deshacer.',
              EstadoTicket.cerrado,
            ),
            AccionAdmin.cerrar => (
              'Cerrar ticket',
              'Un ticket cerrado ya no se puede modificar.',
              EstadoTicket.cerrado,
            ),
            _ => (
              'Devolver al técnico',
              'El ticket vuelve a "en proceso" para que el técnico lo revise.',
              EstadoTicket.enProceso,
            ),
          };
          final ok = await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: Text(titulo),
              content: Text(texto),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Confirmar'),
                ),
              ],
            ),
          );
          if (ok != true) return;
          await repo.cambiarEstado(t.id, destino);
          mensajero.showSnackBar(SnackBar(content: Text('$titulo: listo')));
      }
      ref.invalidate(ticketProvider(t.id));
      ref.invalidate(eventosTicketProvider(t.id));
    } catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticket = ref.watch(ticketProvider(ticketId));
    return ticket.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text(
          mensajeDeError(e),
          style: const TextStyle(color: colorError),
        ),
      ),
      data: (t) => SingleChildScrollView(
        padding: margenPantalla(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton.icon(
              onPressed: () => context.go('/admin/tickets'),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: const Text('Tickets'),
            ),
            const SizedBox(height: espacio8),
            // Título y acciones: en el celular las acciones bajan a otra línea.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: espacio8,
              runSpacing: espacio8,
              children: [
                Text(
                  'Ticket ${t.equipoCodigo ?? ''}',
                  style: const TextStyle(
                    fontSize: tamano24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Wrap(
                  spacing: espacio8,
                  runSpacing: espacio8,
                  children: [
                    if (t.estado == EstadoTicket.abierto && t.tecnicoId == null)
                      BotonAsignarAuto(ticketId: t.id),
                    for (final a in accionesAdmin(t.estado))
                      a == AccionAdmin.descartar
                          ? OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colorError,
                              ),
                              onPressed: () => _ejecutar(context, ref, t, a),
                              child: Text(etiquetaAccionAdmin(a)),
                            )
                          : FilledButton.tonal(
                              onPressed: () => _ejecutar(context, ref, t, a),
                              child: Text(etiquetaAccionAdmin(a)),
                            ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: espacio24),
            // En el celular las dos columnas se apilan.
            if (esAngosto(context))
              Column(
                children: [
                  ResumenReporte(ticket: t),
                  const SizedBox(height: espacio16),
                  _Prioridad(ticket: t),
                  const SizedBox(height: espacio16),
                  AtencionLectura(ticket: t),
                  const SizedBox(height: espacio16),
                  FotosTicket(ticketId: t.id),
                  const SizedBox(height: espacio16),
                  SeguimientoTicket(ticketId: t.id),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        ResumenReporte(ticket: t),
                        const SizedBox(height: espacio16),
                        AtencionLectura(ticket: t),
                        const SizedBox(height: espacio16),
                        FotosTicket(ticketId: t.id),
                      ],
                    ),
                  ),
                  const SizedBox(width: espacio24),
                  SizedBox(
                    width: 340,
                    child: Column(
                      children: [
                        _Prioridad(ticket: t),
                        const SizedBox(height: espacio16),
                        SeguimientoTicket(ticketId: t.id),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Prioridad extends ConsumerWidget {
  final Ticket ticket;
  const _Prioridad({required this.ticket});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SeccionTicket(
      titulo: 'Prioridad',
      child: SegmentedButton<PrioridadTicket>(
        segments: const [
          ButtonSegment(value: PrioridadTicket.baja, label: Text('Baja')),
          ButtonSegment(value: PrioridadTicket.media, label: Text('Media')),
          ButtonSegment(value: PrioridadTicket.alta, label: Text('Alta')),
        ],
        selected: {ticket.prioridad},
        onSelectionChanged: ticket.estado == EstadoTicket.cerrado
            ? null
            : (v) async {
                final mensajero = ScaffoldMessenger.of(context);
                try {
                  await ref
                      .read(ticketsRepoProvider)
                      .cambiarPrioridad(ticket.id, v.first);
                  ref.invalidate(ticketProvider(ticket.id));
                } catch (e) {
                  mensajero.showSnackBar(
                    SnackBar(content: Text(mensajeDeError(e))),
                  );
                }
              },
      ),
    );
  }
}

/// Elige un técnico activo; muestra cuántos tickets lleva cada uno.
class _DialogoTecnico extends ConsumerWidget {
  final String? actualId;
  const _DialogoTecnico({required this.actualId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AlertDialog(
      title: const Text('Asignar técnico'),
      content: SizedBox(
        width: 360,
        child: ref
            .watch(cargaTecnicosProvider)
            .when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(
                mensajeDeError(e),
                style: const TextStyle(color: colorError),
              ),
              data: (lista) {
                final tecnicos = lista.where((t) => t.id != actualId).toList();
                if (tecnicos.isEmpty) {
                  return const Text('No hay otros técnicos activos.');
                }
                final hayDisponibles = tecnicos.any((t) => t.disponible);
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!hayDisponibles)
                        const Padding(
                          padding: EdgeInsets.only(bottom: espacio8),
                          child: Text(
                            'Todos los técnicos están al máximo (4 tickets activos).',
                            style: TextStyle(
                              fontSize: tamano12,
                              color: colorTextoSecundario,
                            ),
                          ),
                        ),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            for (final t in tecnicos)
                              ListTile(
                                enabled: t.disponible,
                                title: Text(
                                  t.nombre,
                                  style: TextStyle(
                                    color: t.disponible
                                        ? null
                                        : colorTextoSecundario,
                                  ),
                                ),
                                subtitle: Text(
                                  t.disponible
                                      ? '${t.activos} de 4 tickets activos'
                                      : '${t.activos} de 4 activos (lleno)',
                                ),
                                onTap: t.disponible
                                    ? () => Navigator.pop(context, t.id)
                                    : null,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}

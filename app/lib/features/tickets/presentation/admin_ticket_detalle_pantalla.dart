// Detalle del ticket para el admin en escritorio. Capa: features/tickets (RF-06/RF-08).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/responsivo.dart';
import '../domain/acciones_admin.dart';
import '../domain/ticket.dart';
import 'acciones_ticket.dart';
import 'boton_asignar_auto.dart';
import 'fotos_ticket.dart';
import 'tickets_providers.dart';
import 'widgets_ticket.dart';

/// Ruta `/admin/tickets/:id`: mismas acciones que la web (accionesAdmin).
class AdminTicketDetallePantalla extends ConsumerWidget {
  final String ticketId;
  const AdminTicketDetallePantalla({super.key, required this.ticketId});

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
                              onPressed: () =>
                                  ejecutarAccionTicket(context, ref, t, a),
                              child: Text(etiquetaAccionAdmin(a)),
                            )
                          : FilledButton.tonal(
                              onPressed: () =>
                                  ejecutarAccionTicket(context, ref, t, a),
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

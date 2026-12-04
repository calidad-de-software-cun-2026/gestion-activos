// Detalle de solo lectura del empleado. Capa: features/tickets/presentation (RF-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../domain/ticket.dart';
import 'tickets_providers.dart';
import 'widgets_ticket.dart';

/// Ruta `/empleado/tickets/:id`: reporte, técnico, solución y seguimiento.
class EmpleadoTicketDetallePantalla extends ConsumerWidget {
  final String ticketId;
  const EmpleadoTicketDetallePantalla({super.key, required this.ticketId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticket = ref.watch(ticketProvider(ticketId));
    return Scaffold(
      appBar: AppBar(title: const Text('Mi reporte')),
      body: ticket.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            mensajeDeError(e),
            style: const TextStyle(color: colorError),
          ),
        ),
        data: (t) => ListView(
          padding: const EdgeInsets.all(espacio16),
          children: [
            ResumenReporte(ticket: t),
            if (t.estado == EstadoTicket.resuelto ||
                t.estado == EstadoTicket.cerrado) ...[
              const SizedBox(height: espacio12),
              AtencionLectura(ticket: t),
            ],
            const SizedBox(height: espacio12),
            SeguimientoTicket(ticketId: t.id),
          ],
        ),
      ),
    );
  }
}

// Detalle de ticket para empleado (solo lectura). Capa: features/tickets/presentation.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../data/tickets_repositorio.dart';
import '../domain/ticket.dart';

final _tRepoP = Provider(
  (ref) => TicketsRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);
final eventosTicketProvider = FutureProvider.family<List<EventoTicket>, String>(
  (ref, id) => ref.watch(_tRepoP).eventos(id),
);

class EmpleadoTicketDetallePantalla extends ConsumerWidget {
  final Ticket ticket;
  const EmpleadoTicketDetallePantalla({super.key, required this.ticket});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventos = ref.watch(eventosTicketProvider(ticket.id));
    return Scaffold(
      appBar: AppBar(title: Text('Ticket #${ticket.id.substring(0, 8)}')),
      body: ListView(
        padding: const EdgeInsets.all(espacio24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket.equipoCodigo ?? 'Equipo',
                  style: const TextStyle(
                    fontSize: tamano20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              EtiquetaEstado(estado: estadoTicketATexto(ticket.estado)),
            ],
          ),
          const SizedBox(height: espacio16),
          const Text(
            'Descripción',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: colorTextoSecundario,
            ),
          ),
          const SizedBox(height: espacio4),
          Text(ticket.descripcion, style: const TextStyle(fontSize: tamano14)),
          const SizedBox(height: espacio16),
          if (ticket.solucion != null) ...[
            const Text(
              'Solución',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: equipoDisponibleTexto,
              ),
            ),
            const SizedBox(height: espacio4),
            Text(ticket.solucion!, style: const TextStyle(fontSize: tamano14)),
            const SizedBox(height: espacio16),
          ],
          const Text(
            'Seguimiento',
            style: TextStyle(fontSize: tamano16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: espacio12),
          eventos.when(
            data: (evs) => Column(
              children: evs
                  .map(
                    (ev) => Container(
                      margin: const EdgeInsets.only(bottom: espacio8),
                      padding: const EdgeInsets.all(espacio12),
                      decoration: BoxDecoration(
                        color: colorSuperficie,
                        border: Border.all(color: colorBorde),
                        borderRadius: BorderRadius.circular(radioControl),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ev.nota,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: espacio4),
                          Text(
                            '${ev.autorNombre ?? "Sistema"} · ${ev.creadoEn}',
                            style: const TextStyle(
                              fontSize: tamano12,
                              color: colorTextoSecundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                Text(e.toString(), style: const TextStyle(color: colorError)),
          ),
        ],
      ),
    );
  }
}

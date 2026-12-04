// Pantalla admin de tickets escritorio. Capa: features/tickets/presentation (RF-05/RF-06).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../data/tickets_repositorio.dart';
import '../domain/ticket.dart';

final ticketsRepoP = Provider(
  (ref) => TicketsRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);
final ticketsProvider = FutureProvider<List<Ticket>>(
  (ref) => ref.watch(ticketsRepoP).listar(),
);

class AdminTicketsPantalla extends ConsumerWidget {
  const AdminTicketsPantalla({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickets = ref.watch(ticketsProvider);
    return Padding(
      padding: const EdgeInsets.all(espacio24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tickets',
            style: TextStyle(fontSize: tamano24, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: espacio16),
          Expanded(
            child: tickets.when(
              data: (lista) => Container(
                decoration: BoxDecoration(
                  color: colorSuperficie,
                  border: Border.all(color: colorBorde),
                  borderRadius: BorderRadius.circular(radioTarjeta),
                ),
                child: SingleChildScrollView(
                  child: DataTable(
                    headingTextStyle: const TextStyle(
                      fontSize: tamano12,
                      color: colorTextoSecundario,
                      fontWeight: FontWeight.w500,
                    ),
                    dataTextStyle: const TextStyle(
                      fontSize: tamano14,
                      color: colorTexto,
                    ),
                    columns: const [
                      DataColumn(label: Text('EQUIPO')),
                      DataColumn(label: Text('DESCRIPCIÓN')),
                      DataColumn(label: Text('PRIORIDAD')),
                      DataColumn(label: Text('ESTADO')),
                      DataColumn(label: Text('REPORTÓ')),
                      DataColumn(label: Text('TÉCNICO')),
                      DataColumn(label: Text('ACCIONES')),
                    ],
                    rows: lista
                        .map(
                          (t) => DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  t.equipoCodigo ?? '—',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              DataCell(
                                SizedBox(
                                  width: 200,
                                  child: Text(
                                    t.descripcion,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              DataCell(Text(t.prioridad.name)),
                              DataCell(
                                EtiquetaEstado(
                                  estado: estadoTicketATexto(t.estado),
                                ),
                              ),
                              DataCell(Text(t.creadorNombre ?? '—')),
                              DataCell(Text(t.tecnicoNombre ?? 'Sin asignar')),
                              DataCell(
                                TextButton(
                                  onPressed: () =>
                                      _dialogoAsignar(context, ref, t),
                                  child: const Text('Asignar'),
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text(
                mensajeDeError(e),
                style: const TextStyle(color: colorError),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _dialogoAsignar(
    BuildContext context,
    WidgetRef ref,
    Ticket t,
  ) async {
    String? tecId;
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Asignar ticket #${t.id.substring(0, 8)}'),
        content: FutureBuilder<List<Map<String, dynamic>>>(
          future: ref.read(ticketsRepoP).cargaTecnicos(),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const SizedBox(
                height: 60,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final tecs = snap.data!;
            return DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Técnico activo'),
              items: tecs
                  .map(
                    (tc) => DropdownMenuItem(
                      value: tc['id'] as String,
                      child: Text('${tc['nombre']} · ${tc['activos']} activos'),
                    ),
                  )
                  .toList(),
              onChanged: (v) => tecId = v,
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () async {
              if (tecId == null) {
                return;
              }
              try {
                await ref.read(ticketsRepoP).asignar(t.id, tecId!);
                ref.invalidate(ticketsProvider);
                if (c.mounted) {
                  Navigator.pop(c);
                }
              } catch (err) {
                if (c.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(err.toString())));
                }
              }
            },
            child: const Text('Asignar'),
          ),
        ],
      ),
    );
  }
}

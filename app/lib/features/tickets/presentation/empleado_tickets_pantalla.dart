// Pantalla Mis tickets empleado. Capa: features/tickets/presentation (RF-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../data/tickets_repositorio.dart';
import '../domain/ticket.dart';

final _repoP = Provider(
  (ref) => TicketsRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);
final misTicketsProvider = FutureProvider<List<Ticket>>((ref) async {
  final uid = ref.watch(sesionControllerProvider).perfil?.id;
  if (uid == null) return [];
  return ref.watch(_repoP).listarMisTickets(uid);
});

class EmpleadoTicketsPantalla extends ConsumerWidget {
  const EmpleadoTicketsPantalla({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickets = ref.watch(misTicketsProvider);
    return Padding(
      padding: const EdgeInsets.all(espacio16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mis tickets',
            style: TextStyle(fontSize: tamano20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: espacio12),
          Expanded(
            child: tickets.when(
              data: (lista) => RefreshIndicator(
                onRefresh: () async => ref.invalidate(misTicketsProvider),
                child: lista.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 100),
                          Center(
                            child: Text(
                              'No tienes tickets reportados',
                              style: TextStyle(color: colorTextoSecundario),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        itemCount: lista.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: espacio12),
                        itemBuilder: (_, i) {
                          final t = lista[i];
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
                                        t.equipoCodigo ?? 'Equipo',
                                        style: const TextStyle(
                                          fontSize: tamano16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    EtiquetaEstado(
                                      estado: estadoTicketATexto(t.estado),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: espacio8),
                                Text(
                                  t.descripcion,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: tamano14,
                                    color: colorTextoSecundario,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Text(
                  e.toString(),
                  style: const TextStyle(color: colorError),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

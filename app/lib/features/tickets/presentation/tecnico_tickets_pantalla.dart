// Pantalla técnico tickets Android. Capa: features/tickets/presentation (RF-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../data/tickets_repositorio.dart';
import '../domain/ticket.dart';

final tecRepoP = Provider(
  (ref) => TicketsRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);
final tecTicketsProvider = FutureProvider.family<List<Ticket>, bool>((
  ref,
  resueltos,
) async {
  final uid = ref.watch(sesionControllerProvider).perfil?.id;
  if (uid == null) return [];
  return ref.watch(tecRepoP).listarMisTicketsTecnico(uid, resueltos);
});

class TecnicoTicketsPantalla extends ConsumerWidget {
  const TecnicoTicketsPantalla({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis tickets asignados'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Por atender'),
              Tab(text: 'Resueltos'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ListaTecnico(resueltos: false),
            _ListaTecnico(resueltos: true),
          ],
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
    final tickets = ref.watch(tecTicketsProvider(resueltos));
    return tickets.when(
      data: (lista) => lista.isEmpty
          ? const Center(
              child: Text(
                'No hay tickets',
                style: TextStyle(color: colorTextoSecundario),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(espacio16),
              itemCount: lista.length,
              separatorBuilder: (_, index) => const SizedBox(height: espacio12),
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
                          EtiquetaEstado(estado: estadoTicketATexto(t.estado)),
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
                      const SizedBox(height: espacio12),
                      if (!resueltos)
                        FilledButton(
                          onPressed: () async {
                            final sig = siguienteEstadoTecnico(t.estado);
                            if (sig == null) return;
                            await ref
                                .read(tecRepoP)
                                .actualizarEstadoTecnico(
                                  t.id,
                                  estadoTicketATexto(sig),
                                );
                            ref.invalidate(tecTicketsProvider(resueltos));
                          },
                          child: Text(
                            t.estado == EstadoTicket.asignado
                                ? 'Empezar atención'
                                : 'Marcar resuelto',
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Text(
          mensajeDeError(e),
          style: const TextStyle(color: colorError),
        ),
      ),
    );
  }
}

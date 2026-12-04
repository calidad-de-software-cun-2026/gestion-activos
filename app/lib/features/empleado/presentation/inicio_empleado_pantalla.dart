// Pantalla principal de empleado con pestañas y FAB escáner. Capa: features/empleado/presentation.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../equipos/data/equipos_repositorio.dart';
import '../../equipos/domain/equipo.dart';
import '../../tickets/presentation/empleado_tickets_pantalla.dart';
import '../../tickets/presentation/escanear_qr_pantalla.dart';
import '../../tickets/presentation/reportar_ticket_pantalla.dart';
import '../../tickets/presentation/empleado_ticket_detalle_pantalla.dart';
import '../../tickets/data/tickets_repositorio.dart';

final _eqRP = Provider(
  (ref) => EquiposRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);
final misEqP = FutureProvider<List<Equipo>>((ref) async {
  final uid = ref.watch(sesionControllerProvider).perfil?.id;
  if (uid == null) return [];
  return ref.watch(_eqRP).listarMisEquipos(uid);
});

final _tRP = Provider(
  (ref) => TicketsRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);

class InicioEmpleadoPantalla extends ConsumerStatefulWidget {
  const InicioEmpleadoPantalla({super.key});

  @override
  ConsumerState<InicioEmpleadoPantalla> createState() =>
      _InicioEmpleadoPantallaState();
}

class _InicioEmpleadoPantallaState
    extends ConsumerState<InicioEmpleadoPantalla> {
  int indice = 0;

  @override
  Widget build(context) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${perfil?.nombre ?? ""}'),
        actions: [
          IconButton(
            onPressed: () =>
                ref.read(sesionControllerProvider.notifier).cerrarSesion(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: indice == 0
          ? const _TabMisEquipos()
          : const EmpleadoTicketsPantalla(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: indice,
        onDestinationSelected: (i) => setState(() => indice = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.computer),
            label: 'Mis equipos',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            label: 'Mis tickets',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EscanearQrPantalla()),
        ),
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Reportar falla'),
      ),
    );
  }
}

class _TabMisEquipos extends ConsumerWidget {
  const _TabMisEquipos();
  @override
  Widget build(context, ref) {
    final equipos = ref.watch(misEqP);
    return equipos.when(
      data: (lista) => lista.isEmpty
          ? const Center(
              child: Text(
                'Aún no tienes equipos asignados',
                style: TextStyle(color: colorTextoSecundario),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(espacio16),
              itemCount: lista.length,
              separatorBuilder: (_, index) => const SizedBox(height: espacio12),
              itemBuilder: (_, i) {
                final e = lista[i];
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
                              ),
                            ),
                          ),
                          EtiquetaEstado(estado: estadoEquipoATexto(e.estado)),
                        ],
                      ),
                      const SizedBox(height: espacio8),
                      Text(e.tipo, style: const TextStyle(fontSize: tamano14)),
                      const SizedBox(height: espacio12),
                      FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ReportarTicketPantalla(
                              equipoId: e.id,
                              equipoCodigo: e.codigo,
                              equipoTipo: e.tipo,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.bug_report, size: 16),
                        label: const Text('Reportar falla'),
                      ),
                    ],
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Text(err.toString(), style: const TextStyle(color: colorError)),
      ),
    );
  }
}

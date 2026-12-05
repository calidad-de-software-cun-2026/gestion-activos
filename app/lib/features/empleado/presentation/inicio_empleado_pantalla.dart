// Inicio del empleado (Android): Mis equipos y Mis tickets. Capa: features/empleado (RF-05, RF-10).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../equipos/domain/equipo.dart';
import '../../tickets/presentation/tickets_providers.dart';
import '../../tickets/presentation/widgets_ticket.dart';

/// Ruta `/empleado`. El FAB "Reportar falla" abre el escáner.
class InicioEmpleadoPantalla extends ConsumerStatefulWidget {
  const InicioEmpleadoPantalla({super.key});

  @override
  ConsumerState<InicioEmpleadoPantalla> createState() =>
      _InicioEmpleadoPantallaState();
}

class _InicioEmpleadoPantallaState
    extends ConsumerState<InicioEmpleadoPantalla> {
  int _indice = 0;

  @override
  Widget build(BuildContext context) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${perfil?.nombre ?? ''}'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () =>
                ref.read(sesionControllerProvider.notifier).cerrarSesion(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _indice == 0 ? const _MisEquipos() : const _MisTickets(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.computer_outlined),
            label: 'Mis equipos',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            label: 'Mis tickets',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/empleado/escanear'),
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Reportar falla'),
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
          const SizedBox(height: espacio12),
          Wrap(
            spacing: espacio8,
            runSpacing: espacio8,
            children: [
              if (e.estado != EstadoEquipo.dadoDeBaja)
                OutlinedButton.icon(
                  onPressed: () => context.push('/empleado/reportar', extra: e),
                  icon: const Icon(Icons.report_problem_outlined, size: 18),
                  label: const Text('Reportar falla'),
                ),
              TextButton.icon(
                onPressed: () =>
                    context.push('/empleado/equipos/${e.id}/historial'),
                icon: const Icon(Icons.history, size: 18),
                label: const Text('Historial'),
              ),
            ],
          ),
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
    );
  }
}

// Inicio del técnico (Android): tickets asignados. Capa: features/tecnico (RF-07).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../tickets/presentation/tickets_providers.dart';
import '../../tickets/presentation/widgets_ticket.dart';

/// Ruta `/tecnico`. Pestañas "Por atender" y "Resueltos (30 días)", con Realtime.
class InicioTecnicoPantalla extends ConsumerWidget {
  const InicioTecnicoPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(sesionControllerProvider).perfil;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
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
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Por atender'),
              Tab(text: 'Resueltos (30 días)'),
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
    return ListaTickets(
      tickets: ref.watch(ticketsTecnicoProvider(resueltos)),
      textoVacio: resueltos
          ? 'No has resuelto tickets en los últimos 30 días'
          : 'No tienes tickets por atender',
      onRecargar: () => ref.refresh(ticketsTecnicoProvider(resueltos).future),
      onAbrir: (t) => context.push('/tecnico/tickets/${t.id}'),
    );
  }
}

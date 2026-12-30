// Acciones del admin sobre un ticket, con sus diálogos. Capa: features/tickets/presentation (RF-06/RF-08).
// Las comparten la lista y el detalle para que ambas hagan exactamente lo mismo.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../domain/acciones_admin.dart';
import '../domain/ticket.dart';
import 'tickets_providers.dart';

/// Ícono de cada acción en el menú de la lista.
IconData iconoAccionAdmin(AccionAdmin a) => switch (a) {
  AccionAdmin.asignar || AccionAdmin.reasignar => Icons.person_add_alt_outlined,
  AccionAdmin.devolver => Icons.undo,
  AccionAdmin.cerrar => Icons.check_circle_outline,
  AccionAdmin.descartar => Icons.cancel_outlined,
};

void _recargar(WidgetRef ref, String ticketId) {
  ref.invalidate(ticketProvider(ticketId));
  ref.invalidate(eventosTicketProvider(ticketId));
  ref.invalidate(ticketsAdminProvider);
}

/// RF-12: el backend elige al técnico activo con menos tickets activos.
Future<void> asignarTicketAutomatico(
  BuildContext context,
  WidgetRef ref,
  String ticketId,
) async {
  final mensajero = ScaffoldMessenger.of(context);
  try {
    final nombre = await ref
        .read(ticketsRepoProvider)
        .asignarAutomatico(ticketId);
    mensajero.showSnackBar(SnackBar(content: Text('Asignado a $nombre')));
    if (context.mounted) _recargar(ref, ticketId);
  } catch (e) {
    mensajero.showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
  }
}

/// Pide lo necesario (técnico o confirmación) y aplica la acción.
Future<void> ejecutarAccionTicket(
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
    if (context.mounted) _recargar(ref, t.id);
  } catch (e) {
    mensajero.showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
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

// Avisos en pantalla al técnico cuando el admin le asigna un ticket.
// Capa: features/notificaciones/presentation.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/domain/perfil.dart';
import '../../auth/presentation/sesion_provider.dart';

/// Ticket recién asignado al técnico con sesión.
class AvisoTicket {
  /// Identificador del ticket asignado.
  final String ticketId;

  /// Texto corto del reporte, para mostrar en el aviso.
  final String descripcion;

  /// Crea el aviso. Usado por el provider de Realtime.
  const AvisoTicket({required this.ticketId, required this.descripcion});
}

/// Emite un aviso cuando el admin asigna (o reasigna) un ticket al técnico.
///
/// Usa Realtime: Supabase respeta RLS y solo entrega los tickets del técnico.
/// No avisa de los cambios que el propio técnico hace.
final avisosTicketProvider = StreamProvider.autoDispose<AvisoTicket>((ref) {
  final perfil = ref.watch(sesionControllerProvider.select((e) => e.perfil));
  if (perfil == null || perfil.rol != Rol.tecnico) {
    return const Stream<AvisoTicket>.empty();
  }

  final cliente = Supabase.instance.client;
  final controlador = StreamController<AvisoTicket>();
  final canal = cliente
      .channel('avisos-tecnico-${perfil.id}')
      .onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'tickets',
        callback: (payload) {
          final fila = payload.newRecord;
          if (fila['tecnico_id'] != perfil.id) return;
          if (fila['estado'] != 'asignado') return;
          // Si el cambio lo hizo el mismo técnico, no es una asignación nueva.
          if (fila['actualizado_por'] == perfil.id) return;
          final descripcion = (fila['descripcion'] as String?) ?? '';
          controlador.add(
            AvisoTicket(
              ticketId: fila['id'] as String,
              descripcion: descripcion,
            ),
          );
        },
      )
      .subscribe();

  ref.onDispose(() {
    cliente.removeChannel(canal);
    controlador.close();
  });
  return controlador.stream;
});

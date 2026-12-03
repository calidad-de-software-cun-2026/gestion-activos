// Repositorio tickets. Capa: features/tickets/data (RF-05/RF-06/RF-08).
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../domain/ticket.dart';

class TicketsRepositorio {
  final SupabaseClient supabase;
  final ClienteApi api;
  TicketsRepositorio(this.supabase, this.api);

  Future<List<Ticket>> listar() async {
    final data = await supabase
        .from('tickets')
        .select(
          '*, equipo:equipos!tickets_equipo_id_fkey(codigo, tipo, marca, modelo), creador:perfiles!tickets_creado_por_fkey(nombre), tecnico:perfiles!tickets_tecnico_id_fkey(nombre)',
        )
        .order('creado_en', ascending: false);
    return (data as List)
        .map((e) => Ticket.desdeMapa(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<Ticket>> listarMisTickets(String userId) async {
    final data = await supabase
        .from('tickets')
        .select(
          '*, equipo:equipos!tickets_equipo_id_fkey(codigo, tipo, marca, modelo), creador:perfiles!tickets_creado_por_fkey(nombre), tecnico:perfiles!tickets_tecnico_id_fkey(nombre)',
        )
        .eq('creado_por', userId)
        .order('creado_en', ascending: false);
    return (data as List)
        .map((e) => Ticket.desdeMapa(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<Ticket>> listarMisTicketsTecnico(
    String tecId,
    bool resueltos,
  ) async {
    final estados = resueltos
        ? ['resuelto', 'cerrado']
        : ['asignado', 'en_proceso'];
    final data = await supabase
        .from('tickets')
        .select(
          '*, equipo:equipos!tickets_equipo_id_fkey(codigo, tipo, marca, modelo), creador:perfiles!tickets_creado_por_fkey(nombre), tecnico:perfiles!tickets_tecnico_id_fkey(nombre)',
        )
        .eq('tecnico_id', tecId)
        .inFilter('estado', estados)
        .order('creado_en', ascending: false);
    return (data as List)
        .map((e) => Ticket.desdeMapa(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Ticket> crear({
    required String equipoId,
    required String creadoPor,
    required String descripcion,
    required String prioridad,
  }) async {
    final data = await supabase
        .from('tickets')
        .insert({
          'equipo_id': equipoId,
          'creado_por': creadoPor,
          'descripcion': descripcion,
          'prioridad': prioridad,
        })
        .select()
        .single();
    return Ticket.desdeMapa(Map<String, dynamic>.from(data));
  }

  Future<void> actualizarEstadoTecnico(
    String id,
    String estado, {
    String? diagnostico,
    String? solucion,
    String? fechaAtencion,
  }) async {
    final map = <String, dynamic>{'estado': estado};
    if (diagnostico != null) map['diagnostico'] = diagnostico;
    if (solucion != null) map['solucion'] = solucion;
    if (fechaAtencion != null) map['fecha_atencion'] = fechaAtencion;

    await supabase.from('tickets').update(map).eq('id', id);
  }

  Future<void> asignar(String ticketId, String tecnicoId) async {
    await api.postJson('/tickets/$ticketId/asignar', {
      'tecnico_id': tecnicoId,
    }, (_) => null);
  }

  Future<List<Map<String, dynamic>>> cargaTecnicos() async {
    return await api.getJson(
      '/tickets/carga-tecnicos',
      (j) => (j as List).map((e) => Map<String, dynamic>.from(e)).toList(),
    );
  }

  Future<List<EventoTicket>> eventos(String ticketId) async {
    final data = await supabase
        .from('ticket_eventos')
        .select('*, autor:perfiles!ticket_eventos_autor_id_fkey(nombre)')
        .eq('ticket_id', ticketId)
        .order('creado_en', ascending: true);
    return (data as List)
        .map((e) => EventoTicket.desdeMapa(Map<String, dynamic>.from(e)))
        .toList();
  }
}

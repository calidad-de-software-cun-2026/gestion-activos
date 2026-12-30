// Repositorio de tickets. Capa: features/tickets/data (RF-05/RF-06/RF-07/RF-08).
// Lecturas y cambios del técnico/empleado van directo a Supabase (RLS + triggers);
// asignar y la carga de técnicos pasan por el backend.
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../domain/ticket.dart';

const _columnas =
    '*, equipo:equipos!tickets_equipo_id_fkey(codigo, tipo, marca, modelo), '
    'creador:perfiles!tickets_creado_por_fkey(nombre), '
    'tecnico:perfiles!tickets_tecnico_id_fkey(nombre)';

/// Técnico activo con su número de tickets en curso (GET /tickets/carga-tecnicos).
class CargaTecnico {
  final String id;
  final String nombre;
  final int activos;
  final bool disponible;
  const CargaTecnico(this.id, this.nombre, this.activos, this.disponible);
}

class TicketsRepositorio {
  final SupabaseClient supabase;
  final ClienteApi api;
  TicketsRepositorio(this.supabase, this.api);

  List<Ticket> _mapear(dynamic data) => (data as List)
      .map((e) => Ticket.desdeMapa(Map<String, dynamic>.from(e)))
      .toList();

  /// Todos los tickets que el usuario puede ver (el admin ve todos por RLS).
  Future<List<Ticket>> listar() async {
    await _devolverVencidosLazy();
    return _mapear(
      await supabase
          .from('tickets')
          .select(_columnas)
          .order('creado_en', ascending: false),
    );
  }

  /// Devuelve a la cola los tickets vencidos (lazy). Si falla, no rompe la pantalla.
  Future<void> _devolverVencidosLazy() async {
    try {
      await supabase.rpc('devolver_tickets_vencidos', params: {'p_horas': 4});
    } catch (_) {
      // Si la migración no está aplicada o el rol no es admin, ignoramos.
    }
  }

  Future<List<Ticket>> listarDeEmpleado(String usuarioId) async => _mapear(
    await supabase
        .from('tickets')
        .select(_columnas)
        .eq('creado_por', usuarioId)
        .order('creado_en', ascending: false),
  );

  /// Por atender: asignado y en proceso. Resueltos: resuelto y cerrado de los últimos 30 días.
  Future<List<Ticket>> listarDeTecnico(
    String tecnicoId, {
    required bool resueltos,
  }) async {
    var consulta = supabase
        .from('tickets')
        .select(_columnas)
        .eq('tecnico_id', tecnicoId)
        .inFilter(
          'estado',
          resueltos ? ['resuelto', 'cerrado'] : ['asignado', 'en_proceso'],
        );
    if (resueltos) {
      final desde = DateTime.now().toUtc().subtract(const Duration(days: 30));
      consulta = consulta.gte('actualizado_en', desde.toIso8601String());
    }
    return _mapear(await consulta.order('creado_en'));
  }

  Future<Ticket> obtener(String id) async {
    final data = await supabase
        .from('tickets')
        .select(_columnas)
        .eq('id', id)
        .single();
    return Ticket.desdeMapa(Map<String, dynamic>.from(data));
  }

  /// Regla RF-05: el empleado solo envía estos cuatro campos; el resto lo pone la BD.
  Future<Ticket> crear({
    required String equipoId,
    required String creadoPor,
    required String descripcion,
    required PrioridadTicket prioridad,
  }) async {
    final data = await supabase
        .from('tickets')
        .insert({
          'equipo_id': equipoId,
          'creado_por': creadoPor,
          'descripcion': descripcion,
          'prioridad': prioridadTicketATexto(prioridad),
        })
        .select(_columnas)
        .single();
    return Ticket.desdeMapa(Map<String, dynamic>.from(data));
  }

  /// Guarda la atención del técnico sin cambiar el estado.
  Future<void> guardarAtencion(
    String id, {
    required String diagnostico,
    required String solucion,
    String? fechaAtencion,
  }) async {
    await supabase
        .from('tickets')
        .update({
          'diagnostico': diagnostico,
          'solucion': solucion,
          'fecha_atencion': fechaAtencion,
        })
        .eq('id', id);
  }

  /// Cambio de estado; la BD valida quién puede hacer cada transición.
  Future<void> cambiarEstado(String id, EstadoTicket estado) async {
    await supabase
        .from('tickets')
        .update({'estado': estadoTicketATexto(estado)})
        .eq('id', id);
  }

  Future<void> cambiarPrioridad(String id, PrioridadTicket prioridad) async {
    await supabase
        .from('tickets')
        .update({'prioridad': prioridadTicketATexto(prioridad)})
        .eq('id', id);
  }

  Future<void> asignar(String ticketId, String tecnicoId) async {
    await api.postJson<Object?>('/tickets/$ticketId/asignar', {
      'tecnico_id': tecnicoId,
    }, (j) => j);
  }

  /// Regla RF-12: el backend elige al técnico activo con menos carga. Devuelve su nombre.
  Future<String> asignarAutomatico(String ticketId) => api.postJson(
    '/tickets/$ticketId/asignar-auto',
    const {},
    (j) => (j as Map)['tecnico_nombre'] as String,
  );

  Future<List<CargaTecnico>> cargaTecnicos() => api.getJson(
    '/tickets/carga-tecnicos',
    (j) => (j as List)
        .map(
          (e) => CargaTecnico(
            e['id'] as String,
            e['nombre'] as String,
            (e['activos'] as num).toInt(),
            e['disponible'] as bool? ?? ((e['activos'] as num).toInt() < 4),
          ),
        )
        .toList(),
  );

  Future<List<EventoTicket>> eventos(String ticketId) async {
    final data = await supabase
        .from('ticket_eventos')
        .select('*, autor:perfiles!ticket_eventos_autor_id_fkey(nombre)')
        .eq('ticket_id', ticketId)
        .order('creado_en');
    return (data as List)
        .map((e) => EventoTicket.desdeMapa(Map<String, dynamic>.from(e)))
        .toList();
  }
}

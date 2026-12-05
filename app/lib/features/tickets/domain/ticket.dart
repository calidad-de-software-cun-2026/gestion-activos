// Modelos y reglas de tickets. Capa: features/tickets/domain (RF-05/RF-07/RF-08).

enum EstadoTicket { abierto, asignado, enProceso, resuelto, cerrado }

enum PrioridadTicket { baja, media, alta }

EstadoTicket estadoTicketDesdeTexto(String val) {
  switch (val) {
    case 'abierto':
      return EstadoTicket.abierto;
    case 'asignado':
      return EstadoTicket.asignado;
    case 'en_proceso':
      return EstadoTicket.enProceso;
    case 'resuelto':
      return EstadoTicket.resuelto;
    case 'cerrado':
      return EstadoTicket.cerrado;
    default:
      throw ArgumentError('Estado de ticket desconocido: $val');
  }
}

String estadoTicketATexto(EstadoTicket e) {
  switch (e) {
    case EstadoTicket.abierto:
      return 'abierto';
    case EstadoTicket.asignado:
      return 'asignado';
    case EstadoTicket.enProceso:
      return 'en_proceso';
    case EstadoTicket.resuelto:
      return 'resuelto';
    case EstadoTicket.cerrado:
      return 'cerrado';
  }
}

PrioridadTicket prioridadTicketDesdeTexto(String val) {
  switch (val) {
    case 'baja':
      return PrioridadTicket.baja;
    case 'media':
      return PrioridadTicket.media;
    case 'alta':
      return PrioridadTicket.alta;
    default:
      throw ArgumentError('Prioridad desconocida: $val');
  }
}

String prioridadTicketATexto(PrioridadTicket p) {
  switch (p) {
    case PrioridadTicket.baja:
      return 'baja';
    case PrioridadTicket.media:
      return 'media';
    case PrioridadTicket.alta:
      return 'alta';
  }
}

EstadoTicket? siguienteEstadoTecnico(EstadoTicket actual) {
  if (actual == EstadoTicket.asignado) return EstadoTicket.enProceso;
  if (actual == EstadoTicket.enProceso) return EstadoTicket.resuelto;
  return null;
}

class Ticket {
  final String id;
  final String equipoId;
  final String creadoPor;
  final String? tecnicoId;
  final EstadoTicket estado;
  final PrioridadTicket prioridad;
  final String descripcion;
  final String? diagnostico;
  final String? solucion;
  final String? fechaAtencion;
  final String creadoEn;
  final String? equipoCodigo;
  final String? equipoTipo;
  final String? creadorNombre;
  final String? tecnicoNombre;

  const Ticket({
    required this.id,
    required this.equipoId,
    required this.creadoPor,
    this.tecnicoId,
    required this.estado,
    required this.prioridad,
    required this.descripcion,
    this.diagnostico,
    this.solucion,
    this.fechaAtencion,
    required this.creadoEn,
    this.equipoCodigo,
    this.equipoTipo,
    this.creadorNombre,
    this.tecnicoNombre,
  });

  factory Ticket.desdeMapa(Map<String, dynamic> m) {
    final eq = m['equipo'];
    String? c, tp;
    if (eq is Map) {
      c = eq['codigo'] as String?;
      tp = eq['tipo'] as String?;
    }
    final cr = m['creador'];
    String? crNom;
    if (cr is Map) crNom = cr['nombre'] as String?;
    final tc = m['tecnico'];
    String? tcNom;
    if (tc is Map) tcNom = tc['nombre'] as String?;

    return Ticket(
      id: m['id'] as String,
      equipoId: m['equipo_id'] as String,
      creadoPor: m['creado_por'] as String,
      tecnicoId: m['tecnico_id'] as String?,
      estado: estadoTicketDesdeTexto(m['estado'] as String? ?? 'abierto'),
      prioridad: prioridadTicketDesdeTexto(
        m['prioridad'] as String? ?? 'media',
      ),
      descripcion: m['descripcion'] as String? ?? '',
      diagnostico: m['diagnostico'] as String?,
      solucion: m['solucion'] as String?,
      fechaAtencion: m['fecha_atencion'] as String?,
      creadoEn: m['creado_en'] as String? ?? '',
      equipoCodigo: c,
      equipoTipo: tp,
      creadorNombre: crNom,
      tecnicoNombre: tcNom,
    );
  }
}

class EventoTicket {
  final String id;
  final String ticketId;
  final String nota;
  final String? autorNombre;
  final String creadoEn;
  const EventoTicket({
    required this.id,
    required this.ticketId,
    required this.nota,
    this.autorNombre,
    required this.creadoEn,
  });

  factory EventoTicket.desdeMapa(Map<String, dynamic> m) {
    final autor = m['autor'];
    String? nom;
    if (autor is Map) nom = autor['nombre'] as String?;
    return EventoTicket(
      id: m['id'] as String,
      ticketId: m['ticket_id'] as String,
      nota: m['nota'] as String? ?? '',
      autorNombre: nom,
      creadoEn: m['creado_en'] as String? ?? '',
    );
  }
}

// Modelos y reglas de mantenimientos e historial. Capa: features/mantenimientos/domain (RF-09, RF-10).

/// Máximo de caracteres de las observaciones (igual que la BD, 0009).
const maxObservaciones = 1000;

enum TipoMantenimiento { preventivo, correctivo }

extension TipoMantenimientoTexto on TipoMantenimiento {
  /// Valor que guarda la BD.
  String get texto => name;
  String get etiqueta =>
      this == TipoMantenimiento.preventivo ? 'Preventivo' : 'Correctivo';
}

TipoMantenimiento tipoMantenimientoDesdeTexto(String valor) =>
    valor == 'correctivo'
    ? TipoMantenimiento.correctivo
    : TipoMantenimiento.preventivo;

/// aaaa-mm-dd con la fecha local (la columna `fecha` es date, sin hora).
String fechaParaBd(DateTime fecha) {
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${fecha.year}-${dos(fecha.month)}-${dos(fecha.day)}';
}

/// Fecha del mantenimiento como día local. No se usa DateTime.parse + toLocal: llega como
/// medianoche UTC y en Colombia se correría al día anterior.
DateTime fechaDesdeBd(String valor) {
  final partes = valor.substring(0, 10).split('-').map(int.parse).toList();
  return DateTime(partes[0], partes[1], partes[2]);
}

/// dd/mm/aaaa a partir del texto de la BD.
String fechaDia(String valor) {
  final f = fechaDesdeBd(valor);
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(f.day)}/${dos(f.month)}/${f.year}';
}

/// Regla RF-09 en el cliente (la BD tiene la última palabra). null = válido.
String? validarMantenimiento({
  required DateTime fecha,
  required String observaciones,
  DateTime? hoy,
}) {
  final h = hoy ?? DateTime.now();
  final soloHoy = DateTime(h.year, h.month, h.day);
  final soloFecha = DateTime(fecha.year, fecha.month, fecha.day);
  if (soloFecha.isAfter(soloHoy)) {
    return 'La fecha del mantenimiento no puede ser futura';
  }
  if (observaciones.length > maxObservaciones) {
    return 'Las observaciones no pueden superar los $maxObservaciones caracteres';
  }
  return null;
}

class Mantenimiento {
  final String id;
  final String equipoId;
  final String tecnicoId;
  final TipoMantenimiento tipo;
  final String fecha;
  final String? observaciones;
  final String? equipoCodigo;
  final String? tecnicoNombre;
  const Mantenimiento({
    required this.id,
    required this.equipoId,
    required this.tecnicoId,
    required this.tipo,
    required this.fecha,
    this.observaciones,
    this.equipoCodigo,
    this.tecnicoNombre,
  });

  factory Mantenimiento.desdeMapa(Map<String, dynamic> m) => Mantenimiento(
    id: m['id'] as String,
    equipoId: m['equipo_id'] as String,
    tecnicoId: m['tecnico_id'] as String,
    tipo: tipoMantenimientoDesdeTexto(m['tipo'] as String),
    fecha: m['fecha'] as String,
    observaciones: m['observaciones'] as String?,
    equipoCodigo: (m['equipo'] as Map?)?['codigo'] as String?,
    tecnicoNombre: (m['tecnico'] as Map?)?['nombre'] as String?,
  );
}

enum OrigenHistorial { mantenimiento, ticket }

/// Una fila de `historial_equipo()`.
class EventoHistorial {
  final String fecha;
  final OrigenHistorial origen;

  /// preventivo/correctivo, o el estado del ticket.
  final String tipo;
  final String titulo;
  final String? detalle;
  final String? responsable;

  /// id del mantenimiento o del ticket.
  final String referencia;
  const EventoHistorial({
    required this.fecha,
    required this.origen,
    required this.tipo,
    required this.titulo,
    required this.referencia,
    this.detalle,
    this.responsable,
  });

  factory EventoHistorial.desdeMapa(Map<String, dynamic> m) => EventoHistorial(
    fecha: m['fecha'] as String,
    origen: m['origen'] == 'ticket'
        ? OrigenHistorial.ticket
        : OrigenHistorial.mantenimiento,
    tipo: m['tipo'] as String,
    titulo: m['titulo'] as String,
    detalle: m['detalle'] as String?,
    responsable: m['responsable'] as String?,
    referencia: m['referencia'] as String,
  );
}

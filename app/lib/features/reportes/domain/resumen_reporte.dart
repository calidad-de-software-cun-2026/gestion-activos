// Resumen del dashboard que entrega GET /reportes/resumen. Capa: features/reportes/domain (RF-11).

const periodosReporte = [7, 30, 90];

class EquipoConMasTickets {
  final String id;
  final String codigo;
  final String tipo;
  final String? marca;
  final String? modelo;
  final int total;
  const EquipoConMasTickets({
    required this.id,
    required this.codigo,
    required this.tipo,
    required this.total,
    this.marca,
    this.modelo,
  });

  /// "Laptop · Dell · Latitude", sin los datos vacíos.
  String get descripcion =>
      [tipo, marca, modelo].whereType<String>().join(' · ');
}

class ResumenReporte {
  final int dias;
  final Map<String, int> ticketsPorEstado;
  final Map<String, int> equiposPorEstado;
  final Map<String, int> pendientesPorPrioridad;
  final int creadosEnPeriodo;
  final int cerradosEnPeriodo;

  /// null si no se cerró ningún ticket en el periodo (no es 0).
  final double? horasPromedioCierre;
  final Map<String, int> mantenimientosEnPeriodo;
  final List<EquipoConMasTickets> equiposConMasTickets;
  const ResumenReporte({
    required this.dias,
    required this.ticketsPorEstado,
    required this.equiposPorEstado,
    required this.pendientesPorPrioridad,
    required this.creadosEnPeriodo,
    required this.cerradosEnPeriodo,
    required this.horasPromedioCierre,
    required this.mantenimientosEnPeriodo,
    required this.equiposConMasTickets,
  });

  static Map<String, int> _conteos(dynamic m) => {
    for (final e in (m as Map? ?? {}).entries)
      e.key as String: (e.value as num).toInt(),
  };

  factory ResumenReporte.desdeJson(Map<String, dynamic> j) => ResumenReporte(
    dias: (j['dias'] as num).toInt(),
    ticketsPorEstado: _conteos(j['tickets_por_estado']),
    equiposPorEstado: _conteos(j['equipos_por_estado']),
    pendientesPorPrioridad: _conteos(j['pendientes_por_prioridad']),
    creadosEnPeriodo: (j['creados_en_periodo'] as num).toInt(),
    cerradosEnPeriodo: (j['cerrados_en_periodo'] as num).toInt(),
    horasPromedioCierre: (j['horas_promedio_cierre'] as num?)?.toDouble(),
    mantenimientosEnPeriodo: _conteos(j['mantenimientos_en_periodo']),
    equiposConMasTickets: [
      for (final e in (j['equipos_con_mas_tickets'] as List? ?? []))
        EquipoConMasTickets(
          id: e['id'] as String,
          codigo: e['codigo'] as String,
          tipo: e['tipo'] as String,
          marca: e['marca'] as String?,
          modelo: e['modelo'] as String?,
          total: (e['total'] as num).toInt(),
        ),
    ],
  );
}

/// "1 día", "1,5 días", o "—" si no hubo cierres.
String formatoHoras(double? horas) {
  if (horas == null) return '—';
  final dias = horas / 24;
  final redondeado = double.parse(dias.toStringAsFixed(1));
  final texto = redondeado == redondeado.roundToDouble()
      ? redondeado.toStringAsFixed(0)
      : redondeado.toStringAsFixed(1).replaceAll('.', ',');
  return '$texto ${texto == '1' ? 'día' : 'días'}';
}

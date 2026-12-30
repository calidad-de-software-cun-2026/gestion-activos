// Modelo de equipo. Capa: features/equipos/domain (RF-03/RF-04).
enum EstadoEquipo { disponible, asignado, enMantenimiento, dadoDeBaja }

/// Tipos más comunes en una empresa. El admin elige uno; "Otro" permite escribir.
const tiposEquipo = <String>[
  'Portátil',
  'Torre',
  'Todo en uno',
  'Monitor',
  'Tablet',
  'Impresora',
  'Escáner',
  'Proyector',
  'Teléfono IP',
  'Periféricos',
  'Router',
  'Switch',
  'UPS',
  'Cámara',
  'DVR',
  'NVR',
  'Datáfono',
  'Otro',
];

EstadoEquipo estadoEquipoDesdeTexto(String valor) {
  switch (valor) {
    case 'disponible':
      return EstadoEquipo.disponible;
    case 'asignado':
      return EstadoEquipo.asignado;
    case 'en_mantenimiento':
      return EstadoEquipo.enMantenimiento;
    case 'dado_de_baja':
      return EstadoEquipo.dadoDeBaja;
    default:
      throw ArgumentError('Estado de equipo desconocido: $valor');
  }
}

String estadoEquipoATexto(EstadoEquipo e) {
  switch (e) {
    case EstadoEquipo.disponible:
      return 'disponible';
    case EstadoEquipo.asignado:
      return 'asignado';
    case EstadoEquipo.enMantenimiento:
      return 'en_mantenimiento';
    case EstadoEquipo.dadoDeBaja:
      return 'dado_de_baja';
  }
}

class Equipo {
  final String id;
  final String codigo;
  final String tipo;
  final String? marca;
  final String? modelo;
  final String? serial;
  final EstadoEquipo estado;
  final String? ubicacion;
  final String? observaciones;
  final String? asignadoA;
  final String? asignadoNombre;
  const Equipo({
    required this.id,
    required this.codigo,
    required this.tipo,
    this.marca,
    this.modelo,
    this.serial,
    required this.estado,
    this.ubicacion,
    this.observaciones,
    this.asignadoA,
    this.asignadoNombre,
  });

  factory Equipo.desdeMapa(Map<String, dynamic> m) {
    final asig = m['asignado'];
    String? nombre;
    if (asig is Map) nombre = asig['nombre'] as String?;
    return Equipo(
      id: m['id'] as String,
      codigo: m['codigo'] as String? ?? '',
      tipo: m['tipo'] as String? ?? '',
      marca: m['marca'] as String?,
      modelo: m['modelo'] as String?,
      serial: m['serial'] as String?,
      estado: estadoEquipoDesdeTexto(m['estado'] as String? ?? 'disponible'),
      ubicacion: m['ubicacion'] as String?,
      observaciones: m['observaciones'] as String?,
      asignadoA: m['asignado_a'] as String?,
      asignadoNombre: nombre,
    );
  }
}

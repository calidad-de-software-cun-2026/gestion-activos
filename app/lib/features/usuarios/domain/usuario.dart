// Modelo de usuario. Capa: features/usuarios/domain (RF-02).
class Usuario {
  final String id;
  final String nombre;
  final String correo;
  final String rol;
  final bool activo;
  final String creadoEn;
  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    required this.activo,
    required this.creadoEn,
  });
  factory Usuario.desdeMapa(Map<String, dynamic> m) => Usuario(
    id: m['id'] as String,
    nombre: m['nombre'] as String? ?? '',
    correo: m['correo'] as String? ?? '',
    rol: m['rol'] as String? ?? 'empleado',
    activo: m['activo'] as bool? ?? false,
    creadoEn: m['creado_en'] as String? ?? '',
  );
}

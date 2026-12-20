// Modelo de dominio de perfil de usuario.
// Capa: features/auth/domain; usado por repositorio, router y UI.

/// Roles soportados por la aplicación. Usado en lógica de acceso (RF-01).
enum Rol { admin, tecnico, empleado }

/// Perfil autenticado del usuario. Usado en sesión y navegación.
class Perfil {
  /// Identificador del usuario.
  final String id;

  /// Nombre visible del usuario.
  final String nombre;

  /// Rol del usuario.
  final Rol rol;

  /// Indica si el usuario está activo.
  final bool activo;

  /// true = debe cambiar la contraseña antes de usar el sistema.
  final bool debeCambiarContrasena;

  /// Crea un perfil. Usado por desdeMapa y pruebas.
  const Perfil({
    required this.id,
    required this.nombre,
    required this.rol,
    required this.activo,
    this.debeCambiarContrasena = false,
  });

  /// Construye Perfil desde mapa de Supabase. Usado por AuthRepositorio.
  factory Perfil.desdeMapa(Map<String, dynamic> mapa) {
    final rolTexto = mapa['rol'] as String?;
    final rol = Rol.values
        .where((r) => r.name == rolTexto)
        .cast<Rol?>()
        .firstWhere((r) => r != null, orElse: () => null);
    if (rol == null) {
      throw ArgumentError('Rol desconocido: $rolTexto');
    }

    return Perfil(
      id: mapa['id'] as String,
      nombre: mapa['nombre'] as String? ?? '',
      rol: rol,
      activo: mapa['activo'] as bool? ?? false,
      debeCambiarContrasena:
          mapa['debe_cambiar_contrasena'] as bool? ?? false,
    );
  }
}

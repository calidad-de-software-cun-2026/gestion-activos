// Lógica pura de redirección por sesión, rol y contraseña pendiente.
// Capa: core/router; usada por GoRouter y pruebas (RF-01).

import '../../features/auth/domain/perfil.dart';

/// Ruta donde el usuario define su contraseña al primer ingreso.
const rutaCambioContrasena = '/cambiar-contrasena';

/// Calcula la ruta destino según la sesión. Usada por app_router (RF-01).
/// Devuelve `null` cuando la ubicación actual es válida.
String? calcularRedireccion({
  required Perfil? perfil,
  required bool sesionActiva,
  required String ubicacion,
  bool cargando = false,
  bool debeCambiarContrasena = false,
}) {
  final enLogin = ubicacion == '/login';
  final enSinAcceso = ubicacion == '/sin-acceso';

  // 1) Sin sesión: ir a login (sin-acceso se queda para mostrar el aviso).
  if (!sesionActiva) {
    if (perfil == null && enSinAcceso) return null;
    return enLogin ? null : '/login';
  }

  // 2) Perfil cargándose: quedarse donde está (evita parpadeos al abrir la app).
  if (perfil == null) {
    return (cargando || enLogin) ? null : '/login';
  }

  final inicio = switch (perfil.rol) {
    Rol.admin => '/admin',
    Rol.tecnico => '/tecnico',
    Rol.empleado => '/empleado',
  };

  // 3) Contraseña temporal: cambiarla antes de entrar.
  if (debeCambiarContrasena) {
    return ubicacion == rutaCambioContrasena ? null : rutaCambioContrasena;
  }
  if (ubicacion == rutaCambioContrasena) return inicio;

  // 4) Usuario válido en login/sin-acceso: enviar a su inicio.
  if (enLogin || enSinAcceso) return inicio;

  // 5) Cada rol tiene su parte: una ruta ajena se niega.
  if (ubicacion.startsWith('/admin') && perfil.rol != Rol.admin) {
    return '/sin-acceso';
  }
  if (ubicacion.startsWith('/tecnico') && perfil.rol != Rol.tecnico) {
    return '/sin-acceso';
  }
  if (ubicacion.startsWith('/empleado') && perfil.rol != Rol.empleado) {
    return '/sin-acceso';
  }

  return null;
}

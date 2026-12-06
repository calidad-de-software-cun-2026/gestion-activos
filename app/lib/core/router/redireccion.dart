// Lógica pura de redirección por sesión, rol y plataforma.
// Capa: core/router; usada por GoRouter y pruebas (RF-01).

import '../../features/auth/domain/perfil.dart';

/// Calcula ruta destino según estado de sesión. Usada por app_router (RF-01).
String? calcularRedireccion({
  required Perfil? perfil,
  required bool sesionActiva,
  required String ubicacion,
  required bool esEscritorio,
  bool cargando = false,
}) {
  final enLogin = ubicacion == '/login';
  final enSinAcceso = ubicacion == '/sin-acceso';

  // 1) Sin sesión: ir a login (excepto login/sin-acceso).
  if (!sesionActiva) {
    if (perfil == null && enSinAcceso) return null;
    return enLogin ? null : '/login';
  }

  // 2a) Perfil cargándose: quedarse donde está (evita parpadeos al abrir la app).
  if (perfil == null && cargando) return null;

  // 2b) Sesión con perfil vacío: tratar como desactivado, forzar login.
  if (perfil == null) {
    return enLogin ? null : '/login';
  }

  // 3) Rol/plataforma incorrecta: el admin solo usa escritorio (Windows).
  //    El técnico y el empleado usan Android o Windows.
  final rol = perfil.rol;
  final plataformaCorrecta = rol != Rol.admin || esEscritorio;
  if (!plataformaCorrecta) {
    return enSinAcceso ? null : '/sin-acceso';
  }

  // 4) Usuario válido en login/sin-acceso: enviar a inicio por rol.
  final inicio = switch (rol) {
    Rol.admin => '/admin',
    Rol.tecnico => '/tecnico',
    Rol.empleado => '/empleado',
  };
  if (enLogin || enSinAcceso) {
    return inicio;
  }

  // 5) Restringir acceso a rutas de otros roles.
  if (ubicacion.startsWith('/admin') && rol != Rol.admin) {
    return '/sin-acceso';
  }
  if (ubicacion.startsWith('/tecnico') && rol != Rol.tecnico) {
    return '/sin-acceso';
  }
  if (ubicacion.startsWith('/empleado') && rol != Rol.empleado) {
    return '/sin-acceso';
  }

  return null;
}

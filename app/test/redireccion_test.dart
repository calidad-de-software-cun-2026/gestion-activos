// Pruebas de redirección de router.
// Capa: test; valida calcularRedireccion (RF-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/core/router/redireccion.dart';
import 'package:gestion_activos/features/auth/domain/perfil.dart';

Perfil perfil(String rol) =>
    Perfil(id: 'u1', nombre: 'Usuario', rol: Rol.values.byName(rol), activo: true);

/// Caso corto: perfil, ubicación y resultado esperado.
String? redirige(
  String ubicacion, {
  String? rol,
  bool sesionActiva = true,
  bool cargando = false,
  bool debeCambiarContrasena = false,
}) => calcularRedireccion(
  perfil: rol == null ? null : perfil(rol),
  sesionActiva: sesionActiva,
  ubicacion: ubicacion,
  cargando: cargando,
  debeCambiarContrasena: debeCambiarContrasena,
);

void main() {
  group('calcularRedireccion', () {
    test('sin sesión va a login, salvo en login', () {
      expect(redirige('/admin', sesionActiva: false), '/login');
      expect(redirige('/admin/usuarios', sesionActiva: false), '/login');
      expect(redirige('/login', sesionActiva: false), isNull);
    });

    test('sin sesión en sin-acceso se queda para ver el aviso', () {
      expect(redirige('/sin-acceso', sesionActiva: false), isNull);
    });

    test('perfil vacío va a login, salvo en login o mientras carga', () {
      expect(redirige('/admin'), '/login');
      expect(redirige('/login'), isNull);
      expect(redirige('/admin', cargando: true), isNull);
    });

    test('cada rol desde login va a su inicio', () {
      expect(redirige('/login', rol: 'admin'), '/admin');
      expect(redirige('/login', rol: 'tecnico'), '/tecnico');
      expect(redirige('/login', rol: 'empleado'), '/empleado');
      expect(redirige('/sin-acceso', rol: 'admin'), '/admin');
    });

    test('una ruta de otro rol se niega', () {
      expect(redirige('/admin/usuarios', rol: 'empleado'), '/sin-acceso');
      expect(redirige('/tecnico', rol: 'admin'), '/sin-acceso');
      expect(redirige('/empleado/equipos', rol: 'tecnico'), '/sin-acceso');
    });

    test('usuario nuevo sin cambiar contraseña va a /cambiar-contrasena', () {
      expect(
        redirige('/admin', rol: 'admin', debeCambiarContrasena: true),
        '/cambiar-contrasena',
      );
      expect(
        redirige('/cambiar-contrasena', rol: 'admin', debeCambiarContrasena: true),
        isNull,
      );
    });

    test('usuario existente entra a su inicio sin cambiar contraseña', () {
      expect(redirige('/admin', rol: 'admin'), isNull);
      expect(redirige('/cambiar-contrasena', rol: 'admin'), '/admin');
    });
  });
}

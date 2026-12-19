// Pruebas de redirección de router.
// Capa: test; valida calcularRedireccion (RF-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/core/router/redireccion.dart';
import 'package:gestion_activos/features/auth/domain/perfil.dart';

Perfil perfil(String rol, {bool activo = true}) => Perfil(
  id: 'u1',
  nombre: 'Usuario',
  rol: Rol.values.byName(rol),
  activo: activo,
);

void main() {
  group('calcularRedireccion', () {
    test('sin sesión va a login', () {
      expect(
        calcularRedireccion(
          perfil: null,
          sesionActiva: false,
          ubicacion: '/admin',
          esEscritorio: true,
        ),
        '/login',
      );
    });

    test('sin sesión en login permanece', () {
      expect(
        calcularRedireccion(
          perfil: null,
          sesionActiva: false,
          ubicacion: '/login',
          esEscritorio: true,
        ),
        null,
      );
    });

    test('sesión con perfil vacío va a login', () {
      expect(
        calcularRedireccion(
          perfil: null,
          sesionActiva: true,
          ubicacion: '/admin',
          esEscritorio: true,
        ),
        '/login',
      );
    });

    test('perfil vacío en login permanece', () {
      expect(
        calcularRedireccion(
          perfil: null,
          sesionActiva: true,
          ubicacion: '/login',
          esEscritorio: true,
        ),
        null,
      );
    });

    test('admin en el celular va a /admin', () {
      expect(
        calcularRedireccion(
          perfil: perfil('admin'),
          sesionActiva: true,
          ubicacion: '/login',
          esEscritorio: false,
        ),
        '/admin',
      );
    });

    test('admin en el celular que quedó en sin-acceso vuelve a /admin', () {
      expect(
        calcularRedireccion(
          perfil: perfil('admin'),
          sesionActiva: true,
          ubicacion: '/sin-acceso',
          esEscritorio: false,
        ),
        '/admin',
      );
    });

    test('tecnico en escritorio (Windows) va a /tecnico', () {
      expect(
        calcularRedireccion(
          perfil: perfil('tecnico'),
          sesionActiva: true,
          ubicacion: '/login',
          esEscritorio: true,
        ),
        '/tecnico',
      );
    });

    test('empleado en escritorio (Windows) va a /empleado', () {
      expect(
        calcularRedireccion(
          perfil: perfil('empleado'),
          sesionActiva: true,
          ubicacion: '/login',
          esEscritorio: true,
        ),
        '/empleado',
      );
    });

    test('empleado en escritorio no puede entrar a rutas del admin', () {
      expect(
        calcularRedireccion(
          perfil: perfil('empleado'),
          sesionActiva: true,
          ubicacion: '/admin/usuarios',
          esEscritorio: true,
        ),
        '/sin-acceso',
      );
    });

    test('admin en escritorio desde login va a /admin', () {
      expect(
        calcularRedireccion(
          perfil: perfil('admin'),
          sesionActiva: true,
          ubicacion: '/login',
          esEscritorio: true,
        ),
        '/admin',
      );
    });

    test('tecnico en móvil desde login va a /tecnico', () {
      expect(
        calcularRedireccion(
          perfil: perfil('tecnico'),
          sesionActiva: true,
          ubicacion: '/login',
          esEscritorio: false,
        ),
        '/tecnico',
      );
    });

    test('empleado en móvil desde login va a /empleado', () {
      expect(
        calcularRedireccion(
          perfil: perfil('empleado'),
          sesionActiva: true,
          ubicacion: '/login',
          esEscritorio: false,
        ),
        '/empleado',
      );
    });

    test('admin no puede entrar a ruta tecnico', () {
      expect(
        calcularRedireccion(
          perfil: perfil('admin'),
          sesionActiva: true,
          ubicacion: '/tecnico',
          esEscritorio: true,
        ),
        '/sin-acceso',
      );
    });
    test('perfil cargándose en pantalla de admin no lo saca de ahí', () {
      expect(
        calcularRedireccion(
          perfil: null,
          sesionActiva: true,
          ubicacion: '/admin',
          esEscritorio: true,
          cargando: true,
        ),
        isNull,
      );
    });

    test('sesión con perfil vacío ya cargado va a /login', () {
      expect(
        calcularRedireccion(
          perfil: null,
          sesionActiva: true,
          ubicacion: '/admin',
          esEscritorio: true,
        ),
        '/login',
      );
    });
  });
}

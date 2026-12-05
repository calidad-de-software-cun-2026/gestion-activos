// Pruebas del modelo Perfil.
// Capa: test; valida Perfil.desdeMapa (RF-01).

import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/features/auth/domain/perfil.dart';

void main() {
  test('Perfil.desdeMapa con rol desconocido lanza error', () {
    expect(
      () => Perfil.desdeMapa({
        'id': 'u1',
        'nombre': 'X',
        'rol': 'invitado',
        'activo': true,
      }),
      throwsArgumentError,
    );
  });
}

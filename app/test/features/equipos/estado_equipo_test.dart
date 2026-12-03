import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/features/equipos/domain/equipo.dart';

void main() {
  group('estadoEquipoDesdeTexto', () {
    test('mapea los 4 estados', () {
      expect(estadoEquipoDesdeTexto('disponible'), EstadoEquipo.disponible);
      expect(estadoEquipoDesdeTexto('asignado'), EstadoEquipo.asignado);
      expect(
        estadoEquipoDesdeTexto('en_mantenimiento'),
        EstadoEquipo.enMantenimiento,
      );
      expect(estadoEquipoDesdeTexto('dado_de_baja'), EstadoEquipo.dadoDeBaja);
    });
    test('desconocido lanza error', () {
      expect(() => estadoEquipoDesdeTexto('raro'), throwsArgumentError);
    });
  });

  test('Equipo.desdeMapa con asignado_a nulo y con valor', () {
    final a = Equipo.desdeMapa({
      'id': '1',
      'codigo': 'EQ-1',
      'tipo': 'Portátil',
      'estado': 'disponible',
      'asignado_a': null,
    });
    expect(a.asignadoA, isNull);
    final b = Equipo.desdeMapa({
      'id': '2',
      'codigo': 'EQ-2',
      'tipo': 'Mouse',
      'estado': 'asignado',
      'asignado_a': 'u1',
      'asignado': {'nombre': 'Ana'},
    });
    expect(b.asignadoA, 'u1');
    expect(b.asignadoNombre, 'Ana');
  });
}

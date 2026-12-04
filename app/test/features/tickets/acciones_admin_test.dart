// Pruebas de las reglas de tickets del admin y del modelo. Capa: test (RF-05/RF-06/RF-08).
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/features/tickets/domain/acciones_admin.dart';
import 'package:gestion_activos/features/tickets/domain/ticket.dart';

Map<String, dynamic> _fila({
  String id = 't1',
  String prioridad = 'media',
  String creado = '2026-12-01T10:00:00Z',
  Map<String, dynamic>? tecnico,
}) => {
  'id': id,
  'equipo_id': 'e1',
  'creado_por': 'u1',
  'tecnico_id': tecnico == null ? null : 'tec1',
  'estado': tecnico == null ? 'abierto' : 'asignado',
  'prioridad': prioridad,
  'descripcion': 'No enciende el equipo',
  'creado_en': creado,
  'equipo': {'codigo': 'EQ-0001', 'tipo': 'Laptop'},
  'creador': {'nombre': 'Elena Empleada'},
  'tecnico': tecnico,
};

void main() {
  test('accionesAdmin es igual a la web en los 5 estados', () {
    expect(accionesAdmin(EstadoTicket.abierto), [
      AccionAdmin.asignar,
      AccionAdmin.descartar,
    ]);
    expect(accionesAdmin(EstadoTicket.asignado), [AccionAdmin.reasignar]);
    expect(accionesAdmin(EstadoTicket.enProceso), [AccionAdmin.reasignar]);
    expect(accionesAdmin(EstadoTicket.resuelto), [
      AccionAdmin.devolver,
      AccionAdmin.cerrar,
    ]);
    expect(accionesAdmin(EstadoTicket.cerrado), isEmpty);
  });

  test('siguienteEstadoTecnico: abierto no avanza (lo asigna el admin)', () {
    expect(siguienteEstadoTecnico(EstadoTicket.abierto), isNull);
  });

  test('Ticket.desdeMapa sin técnico y con técnico', () {
    final sin = Ticket.desdeMapa(_fila());
    expect(sin.tecnicoId, isNull);
    expect(sin.tecnicoNombre, isNull);
    expect(sin.equipoCodigo, 'EQ-0001');
    expect(sin.creadorNombre, 'Elena Empleada');

    final con = Ticket.desdeMapa(_fila(tecnico: {'nombre': 'Tomás Técnico'}));
    expect(con.tecnicoId, 'tec1');
    expect(con.tecnicoNombre, 'Tomás Técnico');
    expect(con.estado, EstadoTicket.asignado);
  });

  test(
    'ordenarPorPrioridad: alta primero y, a igual prioridad, el más antiguo',
    () {
      final lista = [
        Ticket.desdeMapa(_fila(id: 'baja', prioridad: 'baja')),
        Ticket.desdeMapa(
          _fila(id: 'media-nueva', creado: '2026-12-03T10:00:00Z'),
        ),
        Ticket.desdeMapa(_fila(id: 'alta', prioridad: 'alta')),
        Ticket.desdeMapa(
          _fila(id: 'media-vieja', creado: '2026-11-20T10:00:00Z'),
        ),
      ];
      expect(ordenarPorPrioridad(lista).map((t) => t.id), [
        'alta',
        'media-vieja',
        'media-nueva',
        'baja',
      ]);
    },
  );
}

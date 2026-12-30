// Pruebas de la Fase 4 en la app: mantenimientos (RF-09), historial (RF-10) y reportes (RF-11).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/features/mantenimientos/domain/mantenimiento.dart';
import 'package:gestion_activos/features/mantenimientos/presentation/formulario_mantenimiento.dart';
import 'package:gestion_activos/features/mantenimientos/presentation/historial_equipo.dart';
import 'package:gestion_activos/features/mantenimientos/presentation/mantenimientos_providers.dart';
import 'package:gestion_activos/features/reportes/domain/resumen_reporte.dart';

final _historial = [
  EventoHistorial.desdeMapa({
    'fecha': '2026-12-01T15:00:00+00:00',
    'origen': 'ticket',
    'tipo': 'cerrado',
    'titulo': 'No enciende la pantalla',
    'detalle': 'Se cambió el cable',
    'responsable': 'Tomás Técnico',
    'referencia': 't1',
  }),
  EventoHistorial.desdeMapa({
    'fecha': '2026-11-25T00:00:00+00:00',
    'origen': 'mantenimiento',
    'tipo': 'preventivo',
    'titulo': 'Mantenimiento preventivo',
    'detalle': null,
    'responsable': null,
    'referencia': 'm1',
  }),
];

Widget _envolver(Widget hijo, List overrides) => ProviderScope(
  overrides: [...overrides],
  child: MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: hijo)),
  ),
);

void main() {
  group('RF-09 reglas de mantenimiento', () {
    final hoy = DateTime(2026, 12, 5, 21, 30);

    test('rechaza fecha futura y observaciones de más de 1000 caracteres', () {
      expect(
        validarMantenimiento(
          fecha: DateTime(2026, 12, 6),
          observaciones: '',
          hoy: hoy,
        ),
        contains('futura'),
      );
      expect(
        validarMantenimiento(
          fecha: DateTime(2026, 12, 5),
          observaciones: 'a' * 1001,
          hoy: hoy,
        ),
        contains('1000'),
      );
      expect(
        validarMantenimiento(
          fecha: DateTime(2026, 12, 5),
          observaciones: 'ok',
          hoy: hoy,
        ),
        isNull,
      );
    });

    test('la fecha de la BD no se corre al día anterior', () {
      expect(fechaDesdeBd('2026-11-25T00:00:00+00:00'), DateTime(2026, 11, 25));
      expect(fechaDia('2026-11-25'), '25/11/2026');
      expect(fechaParaBd(DateTime(2026, 3, 7)), '2026-03-07');
    });
  });

  group('RF-10 historial', () {
    test('desdeMapa acepta detalle y responsable vacíos', () {
      final m = _historial[1];
      expect(m.origen, OrigenHistorial.mantenimiento);
      expect(m.detalle, isNull);
      expect(m.responsable, isNull);
    });

    test('filtrarHistorial separa mantenimientos y tickets', () {
      expect(filtrarHistorial(_historial, FiltroHistorial.todo).length, 2);
      expect(
        filtrarHistorial(_historial, FiltroHistorial.tickets).single.referencia,
        't1',
      );
      expect(
        filtrarHistorial(
          _historial,
          FiltroHistorial.mantenimientos,
        ).single.referencia,
        'm1',
      );
    });

    testWidgets('el widget muestra la lista, filtra y avisa "Sin técnico"', (
      tester,
    ) async {
      String? abierto;
      await tester.pumpWidget(
        _envolver(
          HistorialEquipo(equipoId: 'e1', alTocarTicket: (id) => abierto = id),
          [historialEquipoProvider.overrideWith((ref, id) async => _historial)],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No enciende la pantalla'), findsOneWidget);
      expect(find.text('Responsable: Sin técnico'), findsOneWidget);

      await tester.tap(find.text('No enciende la pantalla'));
      expect(abierto, 't1');

      await tester.tap(find.text('Mantenimientos'));
      await tester.pumpAndSettle();
      expect(find.text('No enciende la pantalla'), findsNothing);
      expect(find.text('Mantenimiento preventivo'), findsOneWidget);
    });
  });

  group('RF-09 formulario', () {
    testWidgets('el admin elige al técnico responsable', (tester) async {
      final tecnicos = [(id: 'tec1', nombre: 'Tomás Técnico')];
      await tester.pumpWidget(
        _envolver(
          FormularioMantenimiento(
            equipoId: 'e1',
            elegirTecnico: true,
            alGuardar: () {},
          ),
          [tecnicosActivosProvider.overrideWith((ref) async => tecnicos)],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Técnico responsable'), findsOneWidget);
    });

    testWidgets(
      'el técnico registra a su nombre, con correctivo desde un ticket',
      (tester) async {
        await tester.pumpWidget(
          _envolver(
            FormularioMantenimiento(
              equipoId: 'e1',
              tecnicoFijoId: 'tec1',
              tipoInicial: TipoMantenimiento.correctivo,
              alGuardar: () {},
            ),
            [],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Técnico responsable'), findsNothing);
        final seleccion = tester.widget<SegmentedButton<TipoMantenimiento>>(
          find.byType(SegmentedButton<TipoMantenimiento>),
        );
        expect(seleccion.selected, {TipoMantenimiento.correctivo});
      },
    );
  });

  group('RF-11 reportes', () {
    test('desdeJson lee el resumen y "—" cuando no hay cierres', () {
      final r = ResumenReporte.desdeJson({
        'dias': 30,
        'tickets_por_estado': {'abierto': 2},
        'equipos_por_estado': {'disponible': 4},
        'pendientes_por_prioridad': {'media': 3},
        'creados_en_periodo': 7,
        'cerrados_en_periodo': 0,
        'horas_promedio_cierre': null,
        'mantenimientos_en_periodo': {'preventivo': 1, 'correctivo': 0},
        'equipos_con_mas_tickets': [
          {
            'id': 'e1',
            'codigo': 'EQ-0001',
            'tipo': 'Laptop',
            'marca': null,
            'modelo': null,
            'total': 3,
          },
        ],
      });
      expect(r.creadosEnPeriodo, 7);
      expect(r.ticketsPorEstado['abierto'], 2);
      expect(r.equiposConMasTickets.single.descripcion, 'Laptop');
      expect(formatoHoras(r.horasPromedioCierre), '—');
      expect(formatoHoras(24), '1 día');
      expect(formatoHoras(36), '1,5 días');
      expect(formatoHoras(12), '0,5 días');
      expect(formatoHoras(48), '2 días');
    });
  });
}

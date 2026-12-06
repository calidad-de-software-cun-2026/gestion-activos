// Pruebas del menú de pestañas deslizable y del encabezado del celular (diseño).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/shared/widgets/encabezado_inicio.dart';
import 'package:gestion_activos/shared/widgets/menu_pestanas.dart';

void main() {
  test('iniciales toma la primera letra del nombre y del último apellido', () {
    expect(iniciales('Ana María Pérez'), 'AP');
    expect(iniciales('  tomás  '), 'T');
    expect(iniciales(''), '?');
  });

  testWidgets(
    'en un celular angosto las pestañas se desplazan y no se montan',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: DefaultTabController(
            length: 3,
            child: Scaffold(
              appBar: barraDeInicio(
                nombre: 'Tomás Técnico',
                rol: 'Técnico',
                alSalir: () {},
                bottom: const MenuPestanas(
                  pestanas: [
                    (icono: Icons.inbox_outlined, texto: 'Por atender'),
                    (icono: Icons.task_alt_rounded, texto: 'Resueltos'),
                    (icono: Icons.build_outlined, texto: 'Mantenimientos'),
                  ],
                ),
              ),
              body: const TabBarView(
                children: [Text('uno'), Text('dos'), Text('tres')],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Hola, Tomás'), findsOneWidget);
      expect(find.text('TT'), findsOneWidget);
      final barra = tester.widget<TabBar>(find.byType(TabBar));
      expect(barra.isScrollable, isTrue);
      expect(tester.takeException(), isNull);

      // Deslizar el contenido cambia de pestaña.
      await tester.fling(find.text('uno'), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('dos'), findsOneWidget);

      // La última pestaña no cabe: el menú se desplaza de lado para mostrarla.
      await tester.ensureVisible(find.text('Mantenimientos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mantenimientos'));
      await tester.pumpAndSettle();
      expect(find.text('tres'), findsOneWidget);
    },
  );
}

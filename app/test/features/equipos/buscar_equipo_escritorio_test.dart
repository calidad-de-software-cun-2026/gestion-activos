// En escritorio (Windows) el escáner se reemplaza por un campo de código (RF-05, RF-09).
// Las pruebas corren en escritorio, así que se ve la versión de Windows.
import 'package:gestion_activos/features/equipos/presentation/escanear_qr_pantalla.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pide un código válido antes de buscar el equipo', (
    tester,
  ) async {
    var elegido = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: EscanearQrPantalla(
            alEncontrar: (_, _) {},
            alternativa: (
              texto: 'Elegir de mis equipos',
              alPresionar: () => elegido = true,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Escribe el código del equipo'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'impresora');
    await tester.tap(find.text('Buscar'));
    await tester.pump();
    expect(find.text('Escribe un código como EQ-0001'), findsOneWidget);

    await tester.tap(find.text('Elegir de mis equipos'));
    expect(elegido, isTrue);
    // Deja pasar la espera de 3 s que permite volver a leer el mismo código.
    await tester.pump(const Duration(seconds: 4));
  });
}

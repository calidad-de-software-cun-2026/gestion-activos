import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/shared/widgets/etiqueta_estado.dart';

void main() {
  testWidgets('EtiquetaEstado muestra texto correcto', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: EtiquetaEstado(estado: 'disponible')),
      ),
    );
    expect(find.text('Disponible'), findsOneWidget);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: EtiquetaEstado(estado: 'en_mantenimiento')),
      ),
    );
    expect(find.text('En mantenimiento'), findsOneWidget);
  });
}

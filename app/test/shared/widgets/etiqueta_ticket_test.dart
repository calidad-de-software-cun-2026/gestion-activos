// Pruebas de la píldora de estado y la prioridad de tickets. Capa: test.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/features/tickets/domain/ticket.dart';
import 'package:gestion_activos/shared/widgets/etiqueta_ticket.dart';

void main() {
  testWidgets('EtiquetaEstadoTicket e IndicadorPrioridad muestran el texto', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(
          children: [
            EtiquetaEstadoTicket(estado: EstadoTicket.enProceso),
            IndicadorPrioridad(prioridad: PrioridadTicket.alta),
          ],
        ),
      ),
    );
    expect(find.text('En proceso'), findsOneWidget);
    expect(find.text('Alta'), findsOneWidget);
  });
}

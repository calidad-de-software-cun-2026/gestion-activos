// Prueba de widget del formulario de reporte. Capa: test (RF-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/features/equipos/domain/equipo.dart';
import 'package:gestion_activos/features/tickets/presentation/reportar_ticket_pantalla.dart';

void main() {
  testWidgets('"Enviar" se habilita solo con 10 caracteres o más', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: ReportarTicketPantalla(
            equipo: Equipo(
              id: 'e1',
              codigo: 'EQ-0001',
              tipo: 'Laptop',
              estado: EstadoEquipo.asignado,
            ),
          ),
        ),
      ),
    );

    FilledButton boton() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Enviar'),
    );

    expect(boton().onPressed, isNull);

    await tester.enterText(find.byType(TextField), '  corto   ');
    await tester.pump();
    expect(boton().onPressed, isNull, reason: 'cuenta sin espacios: 5');

    await tester.enterText(find.byType(TextField), 'No enciende');
    await tester.pump();
    expect(boton().onPressed, isNotNull);
    expect(find.text('EQ-0001'), findsOneWidget);
  });
}

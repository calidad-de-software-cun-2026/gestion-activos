// El admin usa la misma app en el celular: por debajo de 720 px cambia el diseño (RF-01).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/shared/widgets/responsivo.dart';

Future<bool> _angostoCon(WidgetTester tester, double ancho) async {
  late bool resultado;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: Size(ancho, 800)),
      child: Builder(
        builder: (context) {
          resultado = esAngosto(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return resultado;
}

void main() {
  testWidgets('un celular de 390 px usa el diseño angosto', (tester) async {
    expect(await _angostoCon(tester, 390), isTrue);
  });

  testWidgets('una ventana de escritorio de 1280 px usa el menú lateral', (
    tester,
  ) async {
    expect(await _angostoCon(tester, 1280), isFalse);
  });
}

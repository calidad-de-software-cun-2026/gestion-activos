import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/features/tickets/domain/ticket.dart';
import 'package:gestion_activos/features/tickets/domain/codigo_qr.dart';

void main() {
  test('estadoTicketDesdeTexto mapea estados y desconocido lanza error', () {
    expect(estadoTicketDesdeTexto('abierto'), EstadoTicket.abierto);
    expect(estadoTicketDesdeTexto('asignado'), EstadoTicket.asignado);
    expect(estadoTicketDesdeTexto('en_proceso'), EstadoTicket.enProceso);
    expect(estadoTicketDesdeTexto('resuelto'), EstadoTicket.resuelto);
    expect(estadoTicketDesdeTexto('cerrado'), EstadoTicket.cerrado);
    expect(() => estadoTicketDesdeTexto('invalido'), throwsArgumentError);
  });

  test(
    'prioridadTicketDesdeTexto mapea prioridades y desconocido lanza error',
    () {
      expect(prioridadTicketDesdeTexto('baja'), PrioridadTicket.baja);
      expect(prioridadTicketDesdeTexto('media'), PrioridadTicket.media);
      expect(prioridadTicketDesdeTexto('alta'), PrioridadTicket.alta);
      expect(() => prioridadTicketDesdeTexto('extrema'), throwsArgumentError);
    },
  );

  test('siguienteEstadoTecnico avanza según regla', () {
    expect(
      siguienteEstadoTecnico(EstadoTicket.asignado),
      EstadoTicket.enProceso,
    );
    expect(
      siguienteEstadoTecnico(EstadoTicket.enProceso),
      EstadoTicket.resuelto,
    );
    expect(siguienteEstadoTecnico(EstadoTicket.resuelto), isNull);
    expect(siguienteEstadoTecnico(EstadoTicket.cerrado), isNull);
  });

  test('codigoDesdeQr valida formato EQ-0000 y spec', () {
    expect(codigoDesdeQr('EQ-0009'), 'EQ-0009');
    expect(codigoDesdeQr('  EQ-0123 '), 'EQ-0123');
    expect(codigoDesdeQr('eq-0009'), isNull);
    expect(codigoDesdeQr('EQ-12'), isNull);
    expect(codigoDesdeQr('https://example.com'), isNull);
    expect(codigoDesdeQr(''), isNull);
  });
}

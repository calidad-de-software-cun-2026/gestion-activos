// Acciones del admin sobre un ticket. Capa: features/tickets/domain (RF-06/RF-08).
// Equivalente a accionesAdmin de web/src/modules/tickets/tickets.reglas.ts.
import 'ticket.dart';

enum AccionAdmin { asignar, descartar, reasignar, devolver, cerrar }

/// Acciones que la BD permite al admin en cada estado (ver 0005_tickets_reglas.sql).
List<AccionAdmin> accionesAdmin(EstadoTicket estado) => switch (estado) {
  EstadoTicket.abierto => [AccionAdmin.asignar, AccionAdmin.descartar],
  EstadoTicket.asignado || EstadoTicket.enProceso => [AccionAdmin.reasignar],
  EstadoTicket.resuelto => [AccionAdmin.devolver, AccionAdmin.cerrar],
  EstadoTicket.cerrado => [],
};

/// Texto del botón de cada acción. Usada por el detalle de escritorio.
String etiquetaAccionAdmin(AccionAdmin a) => switch (a) {
  AccionAdmin.asignar => 'Asignar técnico',
  AccionAdmin.descartar => 'Descartar',
  AccionAdmin.reasignar => 'Reasignar',
  AccionAdmin.devolver => 'Devolver al técnico',
  AccionAdmin.cerrar => 'Cerrar ticket',
};

/// Ordena por prioridad (alta primero) y luego por antigüedad. Usada por las listas.
List<Ticket> ordenarPorPrioridad(List<Ticket> tickets) {
  int peso(PrioridadTicket p) => switch (p) {
    PrioridadTicket.alta => 0,
    PrioridadTicket.media => 1,
    PrioridadTicket.baja => 2,
  };
  return [...tickets]..sort((a, b) {
    final p = peso(a.prioridad).compareTo(peso(b.prioridad));
    return p != 0 ? p : a.creadoEn.compareTo(b.creadoEn);
  });
}

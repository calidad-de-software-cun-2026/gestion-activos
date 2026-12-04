// Píldora de estado y punto de prioridad de tickets. Capa: shared/widgets (RF-05).
import 'package:flutter/material.dart';
import '../../core/tema/tokens.dart';
import '../../features/tickets/domain/ticket.dart';

/// Etiqueta legible de cada estado de ticket. Usada por listas, detalles y pruebas.
String nombreEstadoTicket(EstadoTicket e) => switch (e) {
  EstadoTicket.abierto => 'Abierto',
  EstadoTicket.asignado => 'Asignado',
  EstadoTicket.enProceso => 'En proceso',
  EstadoTicket.resuelto => 'Resuelto',
  EstadoTicket.cerrado => 'Cerrado',
};

/// Píldora con el estado del ticket. Usada por las pantallas de tickets.
class EtiquetaEstadoTicket extends StatelessWidget {
  final EstadoTicket estado;
  const EtiquetaEstadoTicket({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    final (fondo, texto, punto) = switch (estado) {
      EstadoTicket.abierto => (
        ticketAbiertoFondo,
        ticketAbiertoTexto,
        ticketAbiertoPunto,
      ),
      EstadoTicket.asignado => (
        ticketAsignadoFondo,
        ticketAsignadoTexto,
        ticketAsignadoPunto,
      ),
      EstadoTicket.enProceso => (
        ticketEnProcesoFondo,
        ticketEnProcesoTexto,
        ticketEnProcesoPunto,
      ),
      EstadoTicket.resuelto => (
        ticketResueltoFondo,
        ticketResueltoTexto,
        ticketResueltoPunto,
      ),
      EstadoTicket.cerrado => (
        ticketCerradoFondo,
        ticketCerradoTexto,
        ticketCerradoPunto,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: espacio8 + 2,
        vertical: espacio4,
      ),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(radioPildora),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: punto, shape: BoxShape.circle),
          ),
          const SizedBox(width: espacio8),
          Text(
            nombreEstadoTicket(estado),
            style: TextStyle(
              fontSize: tamano12,
              fontWeight: FontWeight.w500,
              color: texto,
            ),
          ),
        ],
      ),
    );
  }
}

/// Punto de color con el nombre de la prioridad. Usada por las pantallas de tickets.
class IndicadorPrioridad extends StatelessWidget {
  final PrioridadTicket prioridad;
  const IndicadorPrioridad({super.key, required this.prioridad});

  @override
  Widget build(BuildContext context) {
    final (color, texto) = switch (prioridad) {
      PrioridadTicket.baja => (prioridadBaja, 'Baja'),
      PrioridadTicket.media => (prioridadMedia, 'Media'),
      PrioridadTicket.alta => (prioridadAlta, 'Alta'),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: espacio4 + 2),
        Text(
          texto,
          style: const TextStyle(fontSize: tamano12, color: colorTexto),
        ),
      ],
    );
  }
}

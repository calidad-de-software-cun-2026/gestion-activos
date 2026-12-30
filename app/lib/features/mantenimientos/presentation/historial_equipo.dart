// Historial de un equipo (mantenimientos + tickets) para los 3 roles.
// Capa: features/mantenimientos/presentation (RF-10).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_ticket.dart';
import '../../../shared/widgets/menu_acciones.dart';
import '../../tickets/domain/ticket.dart';
import '../../tickets/presentation/widgets_ticket.dart';
import '../domain/mantenimiento.dart';
import 'mantenimientos_providers.dart';

enum FiltroHistorial { todo, mantenimientos, tickets }

/// Aplica el filtro elegido. Pura, para probarla sin widgets.
List<EventoHistorial> filtrarHistorial(
  List<EventoHistorial> eventos,
  FiltroHistorial filtro,
) => switch (filtro) {
  FiltroHistorial.todo => eventos,
  FiltroHistorial.mantenimientos =>
    eventos.where((e) => e.origen == OrigenHistorial.mantenimiento).toList(),
  FiltroHistorial.tickets =>
    eventos.where((e) => e.origen == OrigenHistorial.ticket).toList(),
};

/// Lista con filtro. No hace scroll propio: va dentro del scroll de cada pantalla.
/// Cada rol decide qué pasa al tocar (null = nada) y si hay acciones en los mantenimientos.
class HistorialEquipo extends ConsumerStatefulWidget {
  final String equipoId;
  final void Function(String ticketId)? alTocarTicket;
  final List<AccionMenu> Function(EventoHistorial evento)?
  accionesMantenimiento;
  const HistorialEquipo({
    super.key,
    required this.equipoId,
    this.alTocarTicket,
    this.accionesMantenimiento,
  });

  @override
  ConsumerState<HistorialEquipo> createState() => _HistorialEquipoState();
}

class _HistorialEquipoState extends ConsumerState<HistorialEquipo> {
  FiltroHistorial _filtro = FiltroHistorial.todo;

  @override
  Widget build(BuildContext context) {
    final historial = ref.watch(historialEquipoProvider(widget.equipoId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<FiltroHistorial>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: FiltroHistorial.todo, label: Text('Todo')),
            ButtonSegment(
              value: FiltroHistorial.mantenimientos,
              label: Text('Mantenimientos'),
            ),
            ButtonSegment(
              value: FiltroHistorial.tickets,
              label: Text('Tickets'),
            ),
          ],
          selected: {_filtro},
          onSelectionChanged: (s) => setState(() => _filtro = s.first),
        ),
        const SizedBox(height: espacio16),
        historial.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(espacio24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Text(
            mensajeDeError(e),
            style: const TextStyle(color: colorError),
          ),
          data: (eventos) {
            final lista = filtrarHistorial(eventos, _filtro);
            if (lista.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(espacio24),
                child: Text(
                  'Sin registros para este filtro',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colorTextoSecundario),
                ),
              );
            }
            return Column(
              children: [
                for (final ev in lista) ...[
                  _FilaHistorial(
                    evento: ev,
                    alTocar:
                        ev.origen == OrigenHistorial.ticket &&
                            widget.alTocarTicket != null
                        ? () => widget.alTocarTicket!(ev.referencia)
                        : null,
                    acciones:
                        ev.origen == OrigenHistorial.mantenimiento &&
                            widget.accionesMantenimiento != null
                        ? widget.accionesMantenimiento!(ev)
                        : const [],
                  ),
                  const SizedBox(height: espacio12),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FilaHistorial extends StatelessWidget {
  final EventoHistorial evento;
  final VoidCallback? alTocar;
  final List<AccionMenu> acciones;
  const _FilaHistorial({
    required this.evento,
    required this.acciones,
    this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    final esMant = evento.origen == OrigenHistorial.mantenimiento;
    return Material(
      color: colorSuperficie,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: colorBorde),
        borderRadius: BorderRadius.circular(radioTarjeta),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(radioTarjeta),
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(espacio16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  esMant
                      ? _EtiquetaMantenimiento(
                          tipo: tipoMantenimientoDesdeTexto(evento.tipo),
                        )
                      : EtiquetaEstadoTicket(
                          estado: estadoTicketDesdeTexto(evento.tipo),
                        ),
                  const Spacer(),
                  Text(
                    esMant ? fechaDia(evento.fecha) : fechaCorta(evento.fecha),
                    style: const TextStyle(
                      fontSize: tamano12,
                      color: colorTextoSecundario,
                    ),
                  ),
                  MenuAcciones(
                    nombre: 'el mantenimiento del ${fechaDia(evento.fecha)}',
                    acciones: acciones,
                  ),
                ],
              ),
              const SizedBox(height: espacio8),
              Text(
                evento.titulo,
                style: const TextStyle(
                  fontSize: tamano14,
                  fontWeight: FontWeight.w600,
                  color: colorTexto,
                ),
              ),
              if (evento.detalle != null) ...[
                const SizedBox(height: espacio4),
                Text(
                  evento.detalle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: tamano14,
                    color: colorTextoSecundario,
                  ),
                ),
              ],
              const SizedBox(height: espacio8),
              Text(
                'Responsable: ${evento.responsable ?? 'Sin técnico'}',
                style: const TextStyle(
                  fontSize: tamano12,
                  color: colorTextoSecundario,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EtiquetaMantenimiento extends StatelessWidget {
  final TipoMantenimiento tipo;
  const _EtiquetaMantenimiento({required this.tipo});

  @override
  Widget build(BuildContext context) {
    final preventivo = tipo == TipoMantenimiento.preventivo;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: espacio8,
        vertical: espacio4,
      ),
      decoration: BoxDecoration(
        color: preventivo ? equipoDisponibleFondo : equipoMantenimientoFondo,
        borderRadius: BorderRadius.circular(radioPildora),
      ),
      child: Text(
        tipo.etiqueta,
        style: TextStyle(
          fontSize: tamano12,
          fontWeight: FontWeight.w500,
          color: preventivo ? equipoDisponibleTexto : equipoMantenimientoTexto,
        ),
      ),
    );
  }
}

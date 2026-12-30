// Lista de tickets del admin en escritorio. Capa: features/tickets/presentation (RF-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_ticket.dart';
import '../../../shared/widgets/menu_acciones.dart';
import '../../../shared/widgets/responsivo.dart';
import '../../../shared/widgets/tabla_con_acciones.dart';
import '../domain/acciones_admin.dart';
import '../domain/ticket.dart';
import 'acciones_ticket.dart';
import 'tickets_providers.dart';
import 'widgets_ticket.dart';

/// Filtros de la lista; "pendientes" excluye los cerrados.
enum FiltroTickets { pendientes, todos, abierto, enAtencion, resuelto, cerrado }

bool pasaFiltro(Ticket t, FiltroTickets f) => switch (f) {
  FiltroTickets.pendientes => t.estado != EstadoTicket.cerrado,
  FiltroTickets.todos => true,
  FiltroTickets.abierto => t.estado == EstadoTicket.abierto,
  FiltroTickets.enAtencion =>
    t.estado == EstadoTicket.asignado || t.estado == EstadoTicket.enProceso,
  FiltroTickets.resuelto => t.estado == EstadoTicket.resuelto,
  FiltroTickets.cerrado => t.estado == EstadoTicket.cerrado,
};

const _nombresFiltro = {
  FiltroTickets.pendientes: 'Pendientes',
  FiltroTickets.todos: 'Todos',
  FiltroTickets.abierto: 'Sin asignar',
  FiltroTickets.enAtencion: 'En atención',
  FiltroTickets.resuelto: 'Resueltos por cerrar',
  FiltroTickets.cerrado: 'Cerrados',
};

/// Ruta `/admin/tickets`.
class AdminTicketsPantalla extends ConsumerStatefulWidget {
  const AdminTicketsPantalla({super.key});

  @override
  ConsumerState<AdminTicketsPantalla> createState() =>
      _AdminTicketsPantallaState();
}

class _AdminTicketsPantallaState extends ConsumerState<AdminTicketsPantalla> {
  FiltroTickets _filtro = FiltroTickets.pendientes;
  String _busqueda = '';

  List<AccionMenu> _acciones(Ticket t) => [
    AccionMenu(
      etiqueta: 'Ver detalle',
      icono: Icons.visibility_outlined,
      alElegir: () => context.go('/admin/tickets/${t.id}'),
    ),
    if (t.estado == EstadoTicket.abierto && t.tecnicoId == null)
      AccionMenu(
        etiqueta: 'Asignar automáticamente',
        icono: Icons.auto_mode,
        alElegir: () => asignarTicketAutomatico(context, ref, t.id),
      ),
    for (final a in accionesAdmin(t.estado))
      AccionMenu(
        etiqueta: etiquetaAccionAdmin(a),
        icono: iconoAccionAdmin(a),
        peligro: a == AccionAdmin.descartar,
        alElegir: () => ejecutarAccionTicket(context, ref, t, a),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final tickets = ref.watch(ticketsAdminProvider);
    final angosto = esAngosto(context);
    return Padding(
      padding: margenPantalla(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tickets',
            style: TextStyle(fontSize: tamano24, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: espacio16),
          Wrap(
            spacing: espacio12,
            runSpacing: espacio8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: angosto ? double.infinity : 320,
                child: TextField(
                  onChanged: (v) => setState(() => _busqueda = v),
                  decoration: const InputDecoration(
                    hintText: 'Buscar por código o descripción',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              DropdownButton<FiltroTickets>(
                value: _filtro,
                onChanged: (f) => setState(() => _filtro = f ?? _filtro),
                items: [
                  for (final f in FiltroTickets.values)
                    DropdownMenuItem(value: f, child: Text(_nombresFiltro[f]!)),
                ],
              ),
            ],
          ),
          const SizedBox(height: espacio16),
          Expanded(
            child: tickets.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text(
                mensajeDeError(e),
                style: const TextStyle(color: colorError),
              ),
              data: (lista) {
                final q = _busqueda.trim().toLowerCase();
                final filas =
                    lista
                        .where((t) => pasaFiltro(t, _filtro))
                        .where(
                          (t) =>
                              q.isEmpty ||
                              (t.equipoCodigo ?? '').toLowerCase().contains(
                                q,
                              ) ||
                              t.descripcion.toLowerCase().contains(q),
                        )
                        .toList()
                      ..sort((a, b) {
                        final porFecha = b.creadoEn.compareTo(a.creadoEn);
                        return porFecha != 0 ? porFecha : b.id.compareTo(a.id);
                      });
                if (filas.isEmpty) {
                  return const Center(
                    child: Text(
                      'No hay tickets con estos filtros',
                      style: TextStyle(color: colorTextoSecundario),
                    ),
                  );
                }
                if (angosto) {
                  return ListView.separated(
                    itemCount: filas.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: espacio12),
                    itemBuilder: (context, i) => TarjetaTicket(
                      ticket: filas[i],
                      onTap: () => context.go('/admin/tickets/${filas[i].id}'),
                      acciones: _acciones(filas[i]),
                    ),
                  );
                }
                return TablaConAcciones(
                  columnas: const [
                    'EQUIPO',
                    'DESCRIPCIÓN',
                    'PRIORIDAD',
                    'ESTADO',
                    'REPORTÓ',
                    'TÉCNICO',
                    'CREADO',
                  ],
                  filas: [
                    for (final t in filas)
                      FilaConAcciones(
                        alTocar: () => context.go('/admin/tickets/${t.id}'),
                        celdas: [
                          DataCell(Text(t.equipoCodigo ?? '—')),
                          DataCell(
                            SizedBox(
                              width: 260,
                              child: Text(
                                t.descripcion,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          DataCell(IndicadorPrioridad(prioridad: t.prioridad)),
                          DataCell(EtiquetaEstadoTicket(estado: t.estado)),
                          DataCell(Text(t.creadorNombre ?? '—')),
                          DataCell(Text(t.tecnicoNombre ?? 'Sin asignar')),
                          DataCell(Text(haceCuanto(t.creadoEn))),
                        ],
                        menu: MenuAcciones(
                          nombre: 'el ticket de ${t.equipoCodigo ?? 'equipo'}',
                          acciones: _acciones(t),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

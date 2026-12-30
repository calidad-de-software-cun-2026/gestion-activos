// Piezas visuales de tickets usadas por los 3 roles. Capa: features/tickets/presentation.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_ticket.dart';
import '../../../shared/widgets/menu_acciones.dart';
import '../domain/ticket.dart';
import 'tickets_providers.dart';

/// "hace 3 h", "hace 2 d". Usada por listas.
String haceCuanto(String iso) {
  final fecha = DateTime.tryParse(iso);
  if (fecha == null) return '';
  final d = DateTime.now().difference(fecha);
  if (d.inHours < 1) return 'hace un momento';
  if (d.inHours < 24) return 'hace ${d.inHours} h';
  return 'hace ${d.inDays} d';
}

/// dd/mm/aaaa hh:mm en hora local. Usada por detalles y seguimiento.
String fechaCorta(String iso) {
  final f = DateTime.tryParse(iso)?.toLocal();
  if (f == null) return iso;
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(f.day)}/${dos(f.month)}/${f.year} ${dos(f.hour)}:${dos(f.minute)}';
}

/// Tarjeta de un ticket en las listas móviles.
class TarjetaTicket extends StatelessWidget {
  final Ticket ticket;
  final VoidCallback onTap;
  final List<AccionMenu> acciones;
  const TarjetaTicket({
    super.key,
    required this.ticket,
    required this.onTap,
    this.acciones = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colorSuperficie,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: colorBorde),
        borderRadius: BorderRadius.circular(radioTarjeta),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(radioTarjeta),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(espacio16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ticket.equipoCodigo ?? 'Equipo',
                      style: const TextStyle(
                        fontSize: tamano16,
                        fontWeight: FontWeight.w600,
                        color: colorTexto,
                      ),
                    ),
                  ),
                  EtiquetaEstadoTicket(estado: ticket.estado),
                  MenuAcciones(
                    nombre: 'el ticket de ${ticket.equipoCodigo ?? 'equipo'}',
                    acciones: acciones,
                  ),
                ],
              ),
              const SizedBox(height: espacio8),
              Text(
                ticket.descripcion,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: tamano14,
                  color: colorTextoSecundario,
                ),
              ),
              const SizedBox(height: espacio12),
              Row(
                children: [
                  IndicadorPrioridad(prioridad: ticket.prioridad),
                  const Spacer(),
                  Text(
                    haceCuanto(ticket.creadoEn),
                    style: const TextStyle(
                      fontSize: tamano12,
                      color: colorTextoSecundario,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lista con deslizar para recargar, vacío y error. Usada por empleado y técnico.
class ListaTickets extends StatelessWidget {
  final AsyncValue<List<Ticket>> tickets;
  final String textoVacio;
  final Future<void> Function() onRecargar;
  final void Function(Ticket) onAbrir;
  final List<AccionMenu> Function(Ticket)? acciones;
  const ListaTickets({
    super.key,
    required this.tickets,
    required this.textoVacio,
    required this.onRecargar,
    required this.onAbrir,
    this.acciones,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRecargar,
      child: tickets.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _Desplazable(
          child: Text(
            mensajeDeError(e),
            style: const TextStyle(color: colorError),
          ),
        ),
        data: (lista) => lista.isEmpty
            ? _Desplazable(
                child: Text(
                  textoVacio,
                  style: const TextStyle(color: colorTextoSecundario),
                ),
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(espacio16),
                itemCount: lista.length,
                separatorBuilder: (_, _) => const SizedBox(height: espacio12),
                itemBuilder: (_, i) => TarjetaTicket(
                  ticket: lista[i],
                  onTap: () => onAbrir(lista[i]),
                  acciones: acciones?.call(lista[i]) ?? const [],
                ),
              ),
      ),
    );
  }
}

/// Mensaje centrado que igual permite deslizar para recargar.
class _Desplazable extends StatelessWidget {
  final Widget child;
  const _Desplazable({required this.child});
  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: [
      const SizedBox(height: 160),
      Center(child: child),
    ],
  );
}

/// Tarjeta con título usada en los detalles.
class SeccionTicket extends StatelessWidget {
  final String titulo;
  final Widget child;
  const SeccionTicket({super.key, required this.titulo, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(espacio16),
      decoration: BoxDecoration(
        color: colorSuperficie,
        border: Border.all(color: colorBorde),
        borderRadius: BorderRadius.circular(radioTarjeta),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: tamano16,
              fontWeight: FontWeight.w600,
              color: colorTexto,
            ),
          ),
          const SizedBox(height: espacio12),
          child,
        ],
      ),
    );
  }
}

/// Fila etiqueta / valor. Usada en los detalles.
class DatoTicket extends StatelessWidget {
  final String etiqueta;
  final String? valor;
  const DatoTicket(this.etiqueta, this.valor, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: espacio8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: const TextStyle(
              fontSize: tamano12,
              color: colorTextoSecundario,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            (valor == null || valor!.trim().isEmpty) ? '—' : valor!,
            style: const TextStyle(fontSize: tamano14, color: colorTexto),
          ),
        ],
      ),
    );
  }
}

/// Datos del reporte: equipo, quién reportó, técnico y descripción.
class ResumenReporte extends StatelessWidget {
  final Ticket ticket;
  const ResumenReporte({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    return SeccionTicket(
      titulo: 'Reporte',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              EtiquetaEstadoTicket(estado: t.estado),
              const SizedBox(width: espacio12),
              IndicadorPrioridad(prioridad: t.prioridad),
            ],
          ),
          const SizedBox(height: espacio12),
          DatoTicket(
            'Equipo',
            [t.equipoCodigo, t.equipoTipo].whereType<String>().join(' · '),
          ),
          DatoTicket('Reportó', t.creadorNombre),
          DatoTicket('Técnico', t.tecnicoNombre ?? 'Sin asignar'),
          DatoTicket('Fecha del reporte', fechaCorta(t.creadoEn)),
          DatoTicket('Descripción', t.descripcion),
        ],
      ),
    );
  }
}

/// Diagnóstico y solución en solo lectura (empleado y admin).
class AtencionLectura extends StatelessWidget {
  final Ticket ticket;
  const AtencionLectura({super.key, required this.ticket});

  @override
  Widget build(BuildContext context) {
    final t = ticket;
    final hayAtencion =
        (t.diagnostico ?? '').isNotEmpty || (t.solucion ?? '').isNotEmpty;
    return SeccionTicket(
      titulo: 'Atención del técnico',
      child: hayAtencion
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DatoTicket('Diagnóstico', t.diagnostico),
                DatoTicket('Solución', t.solucion),
                if (t.fechaAtencion != null)
                  DatoTicket('Fecha de atención', t.fechaAtencion),
              ],
            )
          : const Text(
              'El técnico aún no registra el diagnóstico.',
              style: TextStyle(color: colorTextoSecundario),
            ),
    );
  }
}

/// Línea de tiempo del ticket.
class SeguimientoTicket extends ConsumerWidget {
  final String ticketId;
  const SeguimientoTicket({super.key, required this.ticketId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventos = ref.watch(eventosTicketProvider(ticketId));
    return SeccionTicket(
      titulo: 'Seguimiento',
      child: eventos.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) =>
            Text(mensajeDeError(e), style: const TextStyle(color: colorError)),
        data: (lista) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final ev in lista)
              Padding(
                padding: const EdgeInsets.only(bottom: espacio12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 5),
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: colorPrimario,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: espacio12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ev.nota,
                            style: const TextStyle(
                              fontSize: tamano14,
                              fontWeight: FontWeight.w500,
                              color: colorTexto,
                            ),
                          ),
                          Text(
                            '${ev.autorNombre ?? 'Sistema'} · ${fechaCorta(ev.creadoEn)}',
                            style: const TextStyle(
                              fontSize: tamano12,
                              color: colorTextoSecundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

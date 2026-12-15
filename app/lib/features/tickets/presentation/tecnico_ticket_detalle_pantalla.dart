// Detalle y atención del técnico. Capa: features/tickets/presentation (RF-07).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../domain/ticket.dart';
import 'fotos_ticket.dart';
import 'tickets_providers.dart';
import 'widgets_ticket.dart';

/// Ruta `/tecnico/tickets/:id`.
class TecnicoTicketDetallePantalla extends ConsumerWidget {
  final String ticketId;
  const TecnicoTicketDetallePantalla({super.key, required this.ticketId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticket = ref.watch(ticketProvider(ticketId));
    return Scaffold(
      appBar: AppBar(title: const Text('Atención del ticket')),
      body: ticket.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            mensajeDeError(e),
            style: const TextStyle(color: colorError),
          ),
        ),
        data: (t) {
          final activo =
              t.estado == EstadoTicket.asignado ||
              t.estado == EstadoTicket.enProceso;
          return ListView(
            padding: const EdgeInsets.all(espacio16),
            children: [
              ResumenReporte(ticket: t),
              const SizedBox(height: espacio8),
              Wrap(
                spacing: espacio8,
                runSpacing: espacio8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/tecnico/equipos/${t.equipoId}/historial',
                    ),
                    icon: const Icon(Icons.history, size: 18),
                    label: const Text('Historial del equipo'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/tecnico/equipos/${t.equipoId}/mantenimiento?tipo=correctivo',
                    ),
                    icon: const Icon(Icons.build_outlined, size: 18),
                    label: const Text('Registrar mantenimiento'),
                  ),
                ],
              ),
              const SizedBox(height: espacio12),
              // key: al cambiar el estado se reconstruye con los datos guardados.
              if (activo)
                _FormularioAtencion(key: ValueKey(t.estado), ticket: t)
              else
                AtencionLectura(ticket: t),
              const SizedBox(height: espacio12),
              FotosTicket(ticketId: t.id, puedeSubir: activo),
              const SizedBox(height: espacio12),
              SeguimientoTicket(ticketId: t.id),
            ],
          );
        },
      ),
    );
  }
}

class _FormularioAtencion extends ConsumerStatefulWidget {
  final Ticket ticket;
  const _FormularioAtencion({super.key, required this.ticket});

  @override
  ConsumerState<_FormularioAtencion> createState() =>
      _FormularioAtencionState();
}

class _FormularioAtencionState extends ConsumerState<_FormularioAtencion> {
  late final _diagnostico = TextEditingController(
    text: widget.ticket.diagnostico ?? '',
  );
  late final _solucion = TextEditingController(
    text: widget.ticket.solucion ?? '',
  );
  late DateTime? _fecha = DateTime.tryParse(widget.ticket.fechaAtencion ?? '');
  bool _trabajando = false;

  @override
  void dispose() {
    _diagnostico.dispose();
    _solucion.dispose();
    super.dispose();
  }

  String? get _fechaTexto => _fecha == null
      ? null
      : '${_fecha!.year}-${_fecha!.month.toString().padLeft(2, '0')}-'
            '${_fecha!.day.toString().padLeft(2, '0')}';

  bool get _completo =>
      _diagnostico.text.trim().isNotEmpty && _solucion.text.trim().isNotEmpty;

  Future<void> _ejecutar(Future<void> Function() accion, String exito) async {
    setState(() => _trabajando = true);
    final mensajero = ScaffoldMessenger.of(context);
    try {
      await accion();
      mensajero.showSnackBar(SnackBar(content: Text(exito)));
      ref.invalidate(ticketProvider(widget.ticket.id));
      ref.invalidate(eventosTicketProvider(widget.ticket.id));
    } catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _guardar() => _ejecutar(
    () => ref
        .read(ticketsRepoProvider)
        .guardarAtencion(
          widget.ticket.id,
          diagnostico: _diagnostico.text.trim(),
          solucion: _solucion.text.trim(),
          fechaAtencion: _fechaTexto,
        ),
    'Atención guardada',
  );

  Future<void> _avanzar(EstadoTicket siguiente) async {
    final repo = ref.read(ticketsRepoProvider);
    if (siguiente == EstadoTicket.resuelto) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Marcar resuelto'),
          content: const Text(
            'El administrador revisará la solución y cerrará el ticket. '
            'Después ya no podrás editarlo.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Marcar resuelto'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      // Se guarda la atención y se cambia el estado en la misma llamada,
      // porque la BD exige diagnóstico y solución al resolver.
      return _ejecutar(() async {
        await repo.guardarAtencion(
          widget.ticket.id,
          diagnostico: _diagnostico.text.trim(),
          solucion: _solucion.text.trim(),
          fechaAtencion: _fechaTexto,
        );
        await repo.cambiarEstado(widget.ticket.id, siguiente);
      }, 'Ticket resuelto');
    }
    return _ejecutar(
      () => repo.cambiarEstado(widget.ticket.id, siguiente),
      'Atención iniciada',
    );
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final f = await showDatePicker(
      context: context,
      initialDate: _fecha ?? hoy,
      firstDate: hoy.subtract(const Duration(days: 365)),
      lastDate: hoy,
    );
    if (f != null && mounted) setState(() => _fecha = f);
  }

  @override
  Widget build(BuildContext context) {
    // Mientras el ticket está Asignado no se escriben diagnóstico ni solución:
    // el técnico primero inicia la atención y recién ahí aparece el formulario.
    if (widget.ticket.estado == EstadoTicket.asignado) {
      return SeccionTicket(
        titulo: 'Atención',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'El ticket está asignado. Inicia la atención para registrar el diagnóstico y la solución.',
              style: TextStyle(
                fontSize: tamano14,
                color: colorTextoSecundario,
              ),
            ),
            const SizedBox(height: espacio16),
            FilledButton(
              onPressed: _trabajando
                  ? null
                  : () => _avanzar(EstadoTicket.enProceso),
              child: Text(_trabajando ? 'Iniciando...' : 'Empezar atención'),
            ),
          ],
        ),
      );
    }

    final siguiente = siguienteEstadoTecnico(widget.ticket.estado);
    final esResolver = siguiente == EstadoTicket.resuelto;
    return SeccionTicket(
      titulo: 'Atención',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _diagnostico,
            minLines: 2,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Diagnóstico',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: espacio12),
          TextField(
            controller: _solucion,
            minLines: 2,
            maxLines: 6,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Solución',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: espacio12),
          OutlinedButton.icon(
            onPressed: _elegirFecha,
            icon: const Icon(Icons.event_outlined),
            label: Text(
              _fechaTexto == null
                  ? 'Fecha de atención'
                  : 'Atendido el $_fechaTexto',
            ),
          ),
          const SizedBox(height: espacio16),
          OutlinedButton(
            onPressed: _trabajando ? null : _guardar,
            child: const Text('Guardar'),
          ),
          if (siguiente != null) ...[
            const SizedBox(height: espacio8),
            FilledButton(
              onPressed: _trabajando || (esResolver && !_completo)
                  ? null
                  : () => _avanzar(siguiente),
              child: Text(esResolver ? 'Marcar resuelto' : 'Empezar atención'),
            ),
            if (esResolver && !_completo)
              const Padding(
                padding: EdgeInsets.only(top: espacio4),
                child: Text(
                  'Escribe el diagnóstico y la solución para resolver.',
                  style: TextStyle(
                    fontSize: tamano12,
                    color: colorTextoSecundario,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

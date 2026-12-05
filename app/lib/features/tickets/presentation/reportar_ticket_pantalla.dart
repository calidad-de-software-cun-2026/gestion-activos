// Formulario de reporte de falla del empleado. Capa: features/tickets/presentation (RF-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../equipos/domain/equipo.dart';
import '../domain/ticket.dart';
import 'tickets_providers.dart';

const minDescripcion = 10;
const maxDescripcion = 1000;

/// Ruta `/empleado/reportar` (el equipo llega en `extra`).
class ReportarTicketPantalla extends ConsumerStatefulWidget {
  final Equipo equipo;
  const ReportarTicketPantalla({super.key, required this.equipo});

  @override
  ConsumerState<ReportarTicketPantalla> createState() =>
      _ReportarTicketPantallaState();
}

class _ReportarTicketPantallaState
    extends ConsumerState<ReportarTicketPantalla> {
  final _descripcion = TextEditingController();
  PrioridadTicket _prioridad = PrioridadTicket.media;
  bool _enviando = false;

  @override
  void dispose() {
    _descripcion.dispose();
    super.dispose();
  }

  bool get _valido {
    final n = _descripcion.text.trim().length;
    return n >= minDescripcion && n <= maxDescripcion;
  }

  Future<void> _enviar() async {
    final uid = ref.read(sesionControllerProvider).perfil?.id;
    if (uid == null) return;
    setState(() => _enviando = true);
    try {
      final ticket = await ref
          .read(ticketsRepoProvider)
          .crear(
            equipoId: widget.equipo.id,
            creadoPor: uid,
            descripcion: _descripcion.text.trim(),
            prioridad: _prioridad,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Reporte enviado')));
      context.pushReplacement('/empleado/tickets/${ticket.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _enviando = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.equipo;
    return Scaffold(
      appBar: AppBar(title: const Text('Reportar falla')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(espacio16),
          children: [
            Container(
              padding: const EdgeInsets.all(espacio16),
              decoration: BoxDecoration(
                color: colorHoverFila,
                borderRadius: BorderRadius.circular(radioTarjeta),
              ),
              child: Row(
                children: [
                  const Icon(Icons.computer_outlined),
                  const SizedBox(width: espacio12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.codigo,
                          style: const TextStyle(
                            fontSize: tamano16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          [
                            e.tipo,
                            e.marca,
                            e.modelo,
                          ].whereType<String>().join(' · '),
                          style: const TextStyle(
                            fontSize: tamano14,
                            color: colorTextoSecundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: espacio24),
            TextField(
              controller: _descripcion,
              minLines: 4,
              maxLines: 8,
              maxLength: maxDescripcion,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: '¿Qué le pasa al equipo?',
                hintText: 'Ej.: no enciende desde esta mañana',
                helperText: 'Mínimo $minDescripcion caracteres',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: espacio16),
            const Text(
              'Prioridad',
              style: TextStyle(fontSize: tamano14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: espacio8),
            SegmentedButton<PrioridadTicket>(
              segments: const [
                ButtonSegment(value: PrioridadTicket.baja, label: Text('Baja')),
                ButtonSegment(
                  value: PrioridadTicket.media,
                  label: Text('Media'),
                ),
                ButtonSegment(value: PrioridadTicket.alta, label: Text('Alta')),
              ],
              selected: {_prioridad},
              onSelectionChanged: (v) => setState(() => _prioridad = v.first),
            ),
            const SizedBox(height: espacio24),
            FilledButton(
              onPressed: _valido && !_enviando ? _enviar : null,
              child: Text(_enviando ? 'Enviando…' : 'Enviar'),
            ),
          ],
        ),
      ),
    );
  }
}

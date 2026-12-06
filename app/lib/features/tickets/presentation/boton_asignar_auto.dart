// Botón "Asignar automáticamente" del detalle de ticket del admin. Capa: features/tickets/presentation (RF-12).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import 'tickets_providers.dart';

/// Regla RF-12: el backend asigna al técnico activo con menos tickets activos.
class BotonAsignarAuto extends ConsumerStatefulWidget {
  final String ticketId;
  const BotonAsignarAuto({super.key, required this.ticketId});

  @override
  ConsumerState<BotonAsignarAuto> createState() => _BotonAsignarAutoState();
}

class _BotonAsignarAutoState extends ConsumerState<BotonAsignarAuto> {
  bool _cargando = false;

  Future<void> _asignar() async {
    final mensajero = ScaffoldMessenger.of(context);
    setState(() => _cargando = true);
    try {
      final nombre = await ref
          .read(ticketsRepoProvider)
          .asignarAutomatico(widget.ticketId);
      ref.invalidate(ticketProvider(widget.ticketId));
      ref.invalidate(eventosTicketProvider(widget.ticketId));
      mensajero.showSnackBar(SnackBar(content: Text('Asignado a $nombre')));
    } catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: espacio8),
    child: OutlinedButton.icon(
      onPressed: _cargando ? null : _asignar,
      icon: _cargando
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.auto_mode, size: 18),
      label: const Text('Asignar automáticamente'),
    ),
  );
}

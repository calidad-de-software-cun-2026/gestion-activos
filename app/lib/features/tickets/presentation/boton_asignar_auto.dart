// Botón "Asignar automáticamente" del detalle de ticket del admin. Capa: features/tickets/presentation (RF-12).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tema/tokens.dart';
import 'acciones_ticket.dart';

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
    setState(() => _cargando = true);
    await asignarTicketAutomatico(context, ref, widget.ticketId);
    if (mounted) setState(() => _cargando = false);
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

// Pantalla de reporte de falla empleado. Capa: features/tickets/presentation (RF-05).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../data/tickets_repositorio.dart';

final _repoT = Provider(
  (ref) => TicketsRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);

class ReportarTicketPantalla extends ConsumerStatefulWidget {
  final String equipoId;
  final String equipoCodigo;
  final String equipoTipo;
  const ReportarTicketPantalla({
    super.key,
    required this.equipoId,
    required this.equipoCodigo,
    required this.equipoTipo,
  });

  @override
  ConsumerState<ReportarTicketPantalla> createState() =>
      _ReportarTicketPantallaState();
}

class _ReportarTicketPantallaState
    extends ConsumerState<ReportarTicketPantalla> {
  final descC = TextEditingController();
  String prioridad = 'media';
  bool cargando = false;
  String? error;

  @override
  Widget build(BuildContext context) {
    final valido =
        descC.text.trim().length >= 10 && descC.text.trim().length <= 1000;
    return Scaffold(
      appBar: AppBar(title: const Text('Reportar falla')),
      body: Padding(
        padding: const EdgeInsets.all(espacio24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(espacio16),
              decoration: BoxDecoration(
                color: colorHoverFila,
                borderRadius: BorderRadius.circular(radioTarjeta),
              ),
              child: Row(
                children: [
                  const Icon(Icons.computer),
                  const SizedBox(width: espacio12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.equipoCodigo,
                        style: const TextStyle(
                          fontSize: tamano16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        widget.equipoTipo,
                        style: const TextStyle(
                          fontSize: tamano14,
                          color: colorTextoSecundario,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: espacio24),
            const Text(
              'Descripción de la falla (10 - 1000 caracteres)',
              style: TextStyle(fontSize: tamano14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: espacio8),
            TextField(
              controller: descC,
              maxLines: 4,
              maxLength: 1000,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Describe qué ocurre con el equipo...',
              ),
            ),
            const SizedBox(height: espacio16),
            const Text(
              'Prioridad',
              style: TextStyle(fontSize: tamano14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: espacio8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'baja', label: Text('Baja')),
                ButtonSegment(value: 'media', label: Text('Media')),
                ButtonSegment(value: 'alta', label: Text('Alta')),
              ],
              selected: {prioridad},
              onSelectionChanged: (v) => setState(() => prioridad = v.first),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: espacio12),
                child: Text(error!, style: const TextStyle(color: colorError)),
              ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: !valido || cargando ? null : _enviar,
                child: const Text('Enviar reporte'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _enviar() async {
    final uid = ref.read(sesionControllerProvider).perfil?.id;
    if (uid == null) return;
    setState(() {
      cargando = true;
      error = null;
    });
    try {
      await ref
          .read(_repoT)
          .crear(
            equipoId: widget.equipoId,
            creadoPor: uid,
            descripcion: descC.text.trim(),
            prioridad: prioridad,
          );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Reporte enviado')));
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() {
        error = mensajeDeError(e);
        cargando = false;
      });
    }
  }
}

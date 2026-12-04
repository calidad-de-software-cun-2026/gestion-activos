// Detalle y atención de ticket para técnico. Capa: features/tickets/presentation (RF-05/RF-08).
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../data/fotos_repositorio.dart';
import '../data/tickets_repositorio.dart';
import '../domain/ticket.dart';

final _tRP = Provider(
  (ref) => TicketsRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);
final _fRP = Provider((ref) => FotosRepositorio(Supabase.instance.client));
final fotosTicketProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
      (ref, id) => ref.watch(_fRP).listarFotos(id),
    );

class TecnicoTicketDetallePantalla extends ConsumerStatefulWidget {
  final Ticket ticket;
  const TecnicoTicketDetallePantalla({super.key, required this.ticket});

  @override
  ConsumerState<TecnicoTicketDetallePantalla> createState() =>
      _TecnicoTicketDetallePantallaState();
}

class _TecnicoTicketDetallePantallaState
    extends ConsumerState<TecnicoTicketDetallePantalla> {
  late final TextEditingController diagC = TextEditingController(
    text: widget.ticket.diagnostico ?? '',
  );
  late final TextEditingController solC = TextEditingController(
    text: widget.ticket.solucion ?? '',
  );
  String? fechaAtencion = widget.ticket.fechaAtencion;
  bool cargando = false;

  @override
  Widget build(context) {
    final t = widget.ticket;
    final activo =
        t.estado == EstadoTicket.asignado || t.estado == EstadoTicket.enProceso;
    final fotos = ref.watch(fotosTicketProvider(t.id));
    final sig = siguienteEstadoTecnico(t.estado);

    return Scaffold(
      appBar: AppBar(title: Text('Atender ticket #${t.id.substring(0, 8)}')),
      body: ListView(
        padding: const EdgeInsets.all(espacio24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.equipoCodigo ?? 'Equipo',
                  style: const TextStyle(
                    fontSize: tamano20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              EtiquetaEstado(estado: estadoTicketATexto(t.estado)),
            ],
          ),
          const SizedBox(height: espacio16),
          const Text(
            'Descripción del reporte',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: colorTextoSecundario,
            ),
          ),
          Text(t.descripcion),
          const SizedBox(height: espacio24),
          TextField(
            controller: diagC,
            enabled: activo,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Diagnóstico',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: espacio16),
          TextField(
            controller: solC,
            enabled: activo,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Solución',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: espacio16),
          Row(
            children: [
              Expanded(
                child: Text(
                  fechaAtencion != null
                      ? 'Fecha atención: $fechaAtencion'
                      : 'Sin fecha de atención',
                ),
              ),
              if (activo)
                TextButton(
                  onPressed: () async {
                    final dt = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (dt != null) {
                      setState(
                        () => fechaAtencion = dt.toIso8601String().substring(
                          0,
                          10,
                        ),
                      );
                    }
                  },
                  child: const Text('Elegir fecha'),
                ),
            ],
          ),
          const SizedBox(height: espacio16),
          if (activo)
            OutlinedButton(
              onPressed: () async {
                await ref
                    .read(_tRP)
                    .actualizarEstadoTecnico(
                      t.id,
                      estadoTicketATexto(t.estado),
                      diagnostico: diagC.text.trim(),
                      solucion: solC.text.trim(),
                      fechaAtencion: fechaAtencion,
                    );
                if (context.mounted)
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Progreso guardado')),
                  );
              },
              child: const Text('Guardar'),
            ),
          const SizedBox(height: espacio24),
          const Text(
            'Fotos de evidencia',
            style: TextStyle(fontSize: tamano16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: espacio12),
          fotos.when(
            data: (lista) => Column(
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: lista
                      .map(
                        (f) => Image.network(
                          f['url'],
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: espacio12),
                if (activo && lista.length < 5)
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: () =>
                            _tomarFoto(ImageSource.camera, lista.length),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Cámara'),
                      ),
                      const SizedBox(width: espacio12),
                      FilledButton.icon(
                        onPressed: () =>
                            _tomarFoto(ImageSource.gallery, lista.length),
                        icon: const Icon(Icons.photo),
                        label: const Text('Galería'),
                      ),
                      const Spacer(),
                      Text('${lista.length}/5'),
                    ],
                  ),
              ],
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) =>
                Text(e.toString(), style: const TextStyle(color: colorError)),
          ),
          const SizedBox(height: espacio24),
          if (sig != null && activo)
            FilledButton(
              onPressed:
                  sig == EstadoTicket.resuelto &&
                      (diagC.text.trim().isEmpty || solC.text.trim().isEmpty)
                  ? null
                  : () => _cambiarEstado(sig),
              child: Text(
                sig == EstadoTicket.enProceso
                    ? 'Empezar atención'
                    : 'Marcar resuelto',
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _tomarFoto(ImageSource source, int actuales) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 1600,
    );
    if (picked == null) {
      return;
    }
    final file = File(picked.path);
    final size = await file.length();
    if (size > 5 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La foto es muy pesada')));
      }
      return;
    }
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('La foto es muy pesada')));
      return;
    }
    await ref.read(_fRP).subirFoto(widget.ticket.id, file);
    ref.invalidate(fotosTicketProvider(widget.ticket.id));
  }

  Future<void> _cambiarEstado(EstadoTicket sig) async {
    if (sig == EstadoTicket.resuelto) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Marcar resuelto'),
          content: const Text(
            '¿Confirmas que el ticket está resuelto con el diagnóstico y solución ingresados?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Confirmar'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await ref
        .read(_tRP)
        .actualizarEstadoTecnico(
          widget.ticket.id,
          estadoTicketATexto(sig),
          diagnostico: diagC.text.trim(),
          solucion: solC.text.trim(),
          fechaAtencion: fechaAtencion,
        );
    if (mounted) {
      Navigator.pop(context);
    }
  }
}

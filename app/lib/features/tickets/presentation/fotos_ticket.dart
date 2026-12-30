// Galería de fotos de un ticket, con carga para el técnico. Capa: features/tickets (RF-07).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/plataforma.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../data/fotos_repositorio.dart';
import 'tickets_providers.dart';
import 'widgets_ticket.dart';

/// Miniaturas con visor. Si `puedeSubir`, muestra "Cámara" y "Galería" hasta 5 fotos.
class FotosTicket extends ConsumerStatefulWidget {
  final String ticketId;
  final bool puedeSubir;
  const FotosTicket({
    super.key,
    required this.ticketId,
    this.puedeSubir = false,
  });

  @override
  ConsumerState<FotosTicket> createState() => _FotosTicketState();
}

class _FotosTicketState extends ConsumerState<FotosTicket> {
  bool _subiendo = false;

  Future<void> _elegir(ImageSource origen) async {
    final archivo = await ImagePicker().pickImage(
      source: origen,
      imageQuality: 70,
      maxWidth: 1600,
    );
    if (archivo == null) return;
    if (!mounted) return;
    setState(() => _subiendo = true);
    try {
      final bytes = await archivo.readAsBytes();
      await ref.read(fotosRepoProvider).subir(widget.ticketId, bytes);
      ref.invalidate(fotosTicketProvider(widget.ticketId));
    } catch (e) {
      if (!mounted) return;
      final texto = e is FotoMuyPesada ? e.toString() : mensajeDeError(e);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(texto)));
    } finally {
      if (mounted) setState(() => _subiendo = false);
    }
  }

  void _ver(String url) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: InteractiveViewer(
          child: Image.network(url, fit: BoxFit.contain),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fotos = ref.watch(fotosTicketProvider(widget.ticketId));
    return SeccionTicket(
      titulo: 'Fotos',
      child: fotos.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) =>
            Text(mensajeDeError(e), style: const TextStyle(color: colorError)),
        data: (lista) {
          final quedanCupos = lista.length < maxFotosTicket;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.puedeSubir)
                Text(
                  '${lista.length}/$maxFotosTicket',
                  style: const TextStyle(
                    fontSize: tamano12,
                    color: colorTextoSecundario,
                  ),
                ),
              if (lista.isEmpty && !widget.puedeSubir)
                const Text(
                  'Sin fotos',
                  style: TextStyle(color: colorTextoSecundario),
                ),
              if (lista.isNotEmpty) ...[
                const SizedBox(height: espacio8),
                Wrap(
                  spacing: espacio8,
                  runSpacing: espacio8,
                  children: [
                    for (final f in lista)
                      InkWell(
                        onTap: () => _ver(f.url),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(radioControl),
                          child: Image.network(
                            f.url,
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            semanticLabel: 'Foto de evidencia',
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              if (widget.puedeSubir && quedanCupos) ...[
                const SizedBox(height: espacio12),
                if (_subiendo)
                  const LinearProgressIndicator()
                else
                  Row(
                    children: [
                      // En Windows no hay cámara: se elige un archivo del computador.
                      if (!esPlataformaEscritorio()) ...[
                        OutlinedButton.icon(
                          onPressed: () => _elegir(ImageSource.camera),
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: const Text('Cámara'),
                        ),
                        const SizedBox(width: espacio8),
                      ],
                      OutlinedButton.icon(
                        onPressed: () => _elegir(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(
                          esPlataformaEscritorio()
                              ? 'Elegir archivo'
                              : 'Galería',
                        ),
                      ),
                    ],
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

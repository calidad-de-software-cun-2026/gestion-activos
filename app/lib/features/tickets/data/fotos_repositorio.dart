// Fotos de evidencia de tickets. Capa: features/tickets/data (RF-07).
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';

const _bucket = 'fotos-tickets';

/// Máximo de fotos por ticket (lo exige también la política de 0006).
const maxFotosTicket = 5;

/// Límite del bucket (0003_storage.sql).
const maxBytesFoto = 5 * 1024 * 1024;

class FotoTicket {
  final String id;
  final String url;
  const FotoTicket(this.id, this.url);
}

/// La foto supera el límite del bucket después de comprimirla.
class FotoMuyPesada implements Exception {
  @override
  String toString() => 'La foto es muy pesada';
}

class FotosRepositorio {
  final SupabaseClient supabase;
  FotosRepositorio(this.supabase);

  /// Fotos con URL firmada de 1 hora (el bucket es privado).
  Future<List<FotoTicket>> listar(String ticketId) async {
    final data = await supabase
        .from('ticket_fotos')
        .select('id, ruta')
        .eq('ticket_id', ticketId)
        .order('creado_en');
    final filas = (data as List).cast<Map<String, dynamic>>();
    if (filas.isEmpty) return [];
    final resultados = await supabase.storage
        .from(_bucket)
        .createSignedUrlsResult(
          filas.map((f) => f['ruta'] as String).toList(),
          3600,
        );
    // Se empata por ruta: si un archivo falta en Storage, su foto simplemente no se muestra.
    final urls = {
      for (final r in resultados.whereType<SignedUrlSuccess>())
        r.path: r.signedUrl,
    };
    return [
      for (final f in filas)
        if (urls[f['ruta']] case final url?) FotoTicket(f['id'] as String, url),
    ];
  }

  /// Sube a `tickets/<id>/<millis>.jpg` y registra la fila en ticket_fotos.
  Future<void> subir(String ticketId, Uint8List bytes) async {
    if (bytes.length > maxBytesFoto) throw FotoMuyPesada();
    final ruta =
        'tickets/$ticketId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await supabase.storage
        .from(_bucket)
        .uploadBinary(
          ruta,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );
    try {
      await supabase.from('ticket_fotos').insert({
        'ticket_id': ticketId,
        'ruta': ruta,
      });
    } catch (_) {
      // Si la BD rechaza la fila (p. ej. ya hay 5) se intenta no dejar el archivo
      // huérfano. La política de Storage permite borrar dentro de la carpeta del
      // ticket que el técnico está atendiendo (0014).
      try {
        await supabase.storage.from(_bucket).remove([ruta]);
      } catch (_) {}
      rethrow;
    }
  }
}

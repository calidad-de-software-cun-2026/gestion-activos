// Repositorio fotos de tickets. Capa: features/tickets/data (RF-08).
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class FotosRepositorio {
  final SupabaseClient supabase;
  FotosRepositorio(this.supabase);

  Future<List<Map<String, dynamic>>> listarFotos(String ticketId) async {
    final data = await supabase
        .from('ticket_fotos')
        .select('*')
        .eq('ticket_id', ticketId);
    final lista = (data as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final resultado = <Map<String, dynamic>>[];
    for (final f in lista) {
      final path = f['url_storage'] as String;
      final sign = await supabase.storage
          .from('fotos-tickets')
          .createSignedUrl(path, 3600);
      resultado.add({'id': f['id'], 'url': sign});
    }
    return resultado;
  }

  Future<void> subirFoto(String ticketId, File archivo) async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final path = 'tickets/$ticketId/$ts.jpg';
    await supabase.storage.from('fotos-tickets').upload(path, archivo);
    await supabase.from('ticket_fotos').insert({
      'ticket_id': ticketId,
      'url_storage': path,
    });
  }
}

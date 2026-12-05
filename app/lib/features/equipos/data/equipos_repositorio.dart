// Repositorio equipos. Capa: features/equipos/data (RF-03/RF-04).
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../domain/equipo.dart';

class EquiposRepositorio {
  final SupabaseClient supabase;
  final ClienteApi api;
  EquiposRepositorio(this.supabase, this.api);

  Future<List<Equipo>> listar() async {
    final data = await supabase
        .from('equipos')
        .select('*, asignado:perfiles!equipos_asignado_a_fkey(nombre)')
        .order('creado_en', ascending: false);
    return (data as List)
        .map((e) => Equipo.desdeMapa(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Equipo> obtener(String id) async {
    final data = await supabase
        .from('equipos')
        .select('*, asignado:perfiles!equipos_asignado_a_fkey(nombre)')
        .eq('id', id)
        .single();
    return Equipo.desdeMapa(Map<String, dynamic>.from(data));
  }

  /// Equipo con ese código, o null si no existe. Usada por el escáner (RF-05).
  Future<Equipo?> buscarPorCodigo(String codigo) async {
    final data = await supabase
        .from('equipos')
        .select('*, asignado:perfiles!equipos_asignado_a_fkey(nombre)')
        .eq('codigo', codigo)
        .maybeSingle();
    return data == null
        ? null
        : Equipo.desdeMapa(Map<String, dynamic>.from(data));
  }

  Future<List<Equipo>> listarMisEquipos(String usuarioId) async {
    final data = await supabase
        .from('equipos')
        .select('*, asignado:perfiles!equipos_asignado_a_fkey(nombre)')
        .eq('asignado_a', usuarioId)
        .order('creado_en', ascending: false);
    return (data as List)
        .map((e) => Equipo.desdeMapa(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Equipo> crear({
    required String tipo,
    String? marca,
    String? modelo,
    String? serial,
    String? ubicacion,
  }) async {
    final data = await supabase
        .from('equipos')
        .insert({
          'tipo': tipo,
          'marca': (marca?.isEmpty ?? true) ? null : marca,
          'modelo': (modelo?.isEmpty ?? true) ? null : modelo,
          'serial': (serial?.isEmpty ?? true) ? null : serial,
          'ubicacion': (ubicacion?.isEmpty ?? true) ? null : ubicacion,
        })
        .select('*')
        .single();
    return Equipo.desdeMapa(Map<String, dynamic>.from(data));
  }

  Future<void> actualizar(String id, Map<String, dynamic> datos) async {
    await supabase.from('equipos').update(datos).eq('id', id);
  }

  Future<List<Map<String, dynamic>>> empleadosActivos() async {
    final data = await supabase
        .from('perfiles')
        .select('id,nombre')
        .eq('rol', 'empleado')
        .eq('activo', true)
        .order('nombre');
    return (data as List).map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<List<int>> qrPng(String id) => api.getBytes('/equipos/$id/qr');
}

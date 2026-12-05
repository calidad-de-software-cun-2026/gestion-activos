// Acceso a mantenimientos e historial en Supabase. Capa: features/mantenimientos/data (RF-09, RF-10).
// Las reglas (técnico activo, fecha, equipo dado de baja, quién registra) las aplica la BD (0009).
import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/mantenimiento.dart';

/// Técnico para elegir el responsable. Usado por el formulario del admin.
typedef TecnicoOpcion = ({String id, String nombre});

class MantenimientosRepositorio {
  final SupabaseClient supabase;
  MantenimientosRepositorio(this.supabase);

  static const _columnas =
      'id, equipo_id, tecnico_id, tipo, fecha, observaciones, '
      'equipo:equipos!mantenimientos_equipo_id_fkey(codigo), '
      'tecnico:perfiles!mantenimientos_tecnico_id_fkey(nombre)';

  /// Historial del equipo según el rol (la función revisa los permisos).
  Future<List<EventoHistorial>> historial(String equipoId) async {
    final data = await supabase.rpc(
      'historial_equipo',
      params: {'p_equipo_id': equipoId},
    );
    return (data as List)
        .map((e) => EventoHistorial.desdeMapa(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Mantenimiento> obtener(String id) async {
    final data = await supabase
        .from('mantenimientos')
        .select(_columnas)
        .eq('id', id)
        .single();
    return Mantenimiento.desdeMapa(data);
  }

  /// Mantenimientos de un técnico en los últimos [dias] días, del más reciente al más antiguo.
  Future<List<Mantenimiento>> listarDeTecnico(
    String tecnicoId, {
    int dias = 30,
  }) async {
    final desde = DateTime.now().subtract(Duration(days: dias));
    final data = await supabase
        .from('mantenimientos')
        .select(_columnas)
        .eq('tecnico_id', tecnicoId)
        .gte('fecha', fechaParaBd(desde))
        .order('fecha', ascending: false)
        .order('creado_en', ascending: false);
    return (data as List)
        .map((e) => Mantenimiento.desdeMapa(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<TecnicoOpcion>> tecnicosActivos() async {
    final data = await supabase
        .from('perfiles')
        .select('id, nombre')
        .eq('rol', 'tecnico')
        .eq('activo', true)
        .order('nombre');
    return (data as List)
        .map((e) => (id: e['id'] as String, nombre: e['nombre'] as String))
        .toList();
  }

  Map<String, dynamic> _datos({
    required String tecnicoId,
    required TipoMantenimiento tipo,
    required DateTime fecha,
    required String observaciones,
  }) => {
    'tecnico_id': tecnicoId,
    'tipo': tipo.texto,
    'fecha': fechaParaBd(fecha),
    'observaciones': observaciones.trim().isEmpty ? null : observaciones.trim(),
  };

  Future<void> registrar({
    required String equipoId,
    required String tecnicoId,
    required TipoMantenimiento tipo,
    required DateTime fecha,
    required String observaciones,
  }) async {
    await supabase.from('mantenimientos').insert({
      'equipo_id': equipoId,
      ..._datos(
        tecnicoId: tecnicoId,
        tipo: tipo,
        fecha: fecha,
        observaciones: observaciones,
      ),
    });
  }

  /// Solo el admin (RLS). El equipo no cambia al editar.
  Future<void> editar(
    String id, {
    required String tecnicoId,
    required TipoMantenimiento tipo,
    required DateTime fecha,
    required String observaciones,
  }) async {
    await supabase
        .from('mantenimientos')
        .update(
          _datos(
            tecnicoId: tecnicoId,
            tipo: tipo,
            fecha: fecha,
            observaciones: observaciones,
          ),
        )
        .eq('id', id);
  }

  Future<void> eliminar(String id) async {
    await supabase.from('mantenimientos').delete().eq('id', id);
  }
}

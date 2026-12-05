// Providers de mantenimientos, historial y reportes. Capa: features/mantenimientos/presentation.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/api/cliente_api.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../../reportes/data/reportes_repositorio.dart';
import '../../reportes/domain/resumen_reporte.dart';
import '../data/mantenimientos_repositorio.dart';
import '../domain/mantenimiento.dart';

final mantenimientosRepoProvider = Provider(
  (ref) => MantenimientosRepositorio(Supabase.instance.client),
);

final reportesRepoProvider = Provider(
  (ref) => ReportesRepositorio(ClienteApi(Supabase.instance.client)),
);

final historialEquipoProvider = FutureProvider.autoDispose
    .family<List<EventoHistorial>, String>(
      (ref, equipoId) =>
          ref.watch(mantenimientosRepoProvider).historial(equipoId),
    );

/// Mantenimientos del técnico con sesión, últimos 30 días.
final misMantenimientosProvider =
    FutureProvider.autoDispose<List<Mantenimiento>>((ref) async {
      final uid = ref.watch(sesionControllerProvider).perfil?.id;
      if (uid == null) return [];
      return ref.watch(mantenimientosRepoProvider).listarDeTecnico(uid);
    });

final tecnicosActivosProvider = FutureProvider.autoDispose<List<TecnicoOpcion>>(
  (ref) => ref.watch(mantenimientosRepoProvider).tecnicosActivos(),
);

final resumenReporteProvider = FutureProvider.autoDispose
    .family<ResumenReporte, int>(
      (ref, dias) => ref.watch(reportesRepoProvider).resumen(dias),
    );

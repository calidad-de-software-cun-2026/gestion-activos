// Reportes desde el backend. Capa: features/reportes/data (RF-11).
import '../../../core/api/cliente_api.dart';
import '../domain/resumen_reporte.dart';

class ReportesRepositorio {
  final ClienteApi api;
  ReportesRepositorio(this.api);

  Future<ResumenReporte> resumen(int dias) => api.getJson(
    '/reportes/resumen?dias=$dias',
    (j) => ResumenReporte.desdeJson(Map<String, dynamic>.from(j as Map)),
  );
}

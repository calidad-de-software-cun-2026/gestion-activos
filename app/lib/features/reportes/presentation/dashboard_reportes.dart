// Dashboard de métricas del admin en escritorio. Capa: features/reportes/presentation (RF-11).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../../../shared/widgets/etiqueta_ticket.dart';
import '../../mantenimientos/presentation/mantenimientos_providers.dart';
import '../../tickets/domain/ticket.dart';
import '../domain/resumen_reporte.dart';

typedef FilaBarra = ({String etiqueta, int valor, Color color});

const _ordenTickets = [
  'abierto',
  'asignado',
  'en_proceso',
  'resuelto',
  'cerrado',
];
const _ordenEquipos = [
  'disponible',
  'asignado',
  'en_mantenimiento',
  'dado_de_baja',
];

List<FilaBarra> filasTickets(Map<String, int> d) => [
  for (final e in _ordenTickets)
    (
      etiqueta: nombreEstadoTicket(estadoTicketDesdeTexto(e)),
      valor: d[e] ?? 0,
      color: switch (e) {
        'abierto' => ticketAbiertoPunto,
        'asignado' => ticketAsignadoPunto,
        'en_proceso' => ticketEnProcesoPunto,
        'resuelto' => ticketResueltoPunto,
        _ => ticketCerradoPunto,
      },
    ),
];

List<FilaBarra> filasEquipos(Map<String, int> d) => [
  for (final e in _ordenEquipos)
    (
      etiqueta: configEstadoEquipo(e).etiqueta,
      valor: d[e] ?? 0,
      color: configEstadoEquipo(e).punto,
    ),
];

/// Ruta `/admin` (debajo del saludo). Periodo 7/30/90 días; datos de GET /reportes/resumen.
class DashboardReportes extends ConsumerStatefulWidget {
  const DashboardReportes({super.key});

  @override
  ConsumerState<DashboardReportes> createState() => _DashboardReportesState();
}

class _DashboardReportesState extends ConsumerState<DashboardReportes> {
  int _dias = 30;

  @override
  Widget build(BuildContext context) {
    final resumen = ref.watch(resumenReporteProvider(_dias));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: espacio16,
          runSpacing: espacio8,
          children: [
            const Text(
              'Reportes',
              style: TextStyle(fontSize: tamano20, fontWeight: FontWeight.w600),
            ),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (final p in periodosReporte)
                  ButtonSegment(value: p, label: Text('$p días')),
              ],
              selected: {_dias},
              onSelectionChanged: (s) => setState(() => _dias = s.first),
            ),
          ],
        ),
        const SizedBox(height: espacio16),
        resumen.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(espacio48),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Wrap(
            spacing: espacio12,
            runSpacing: espacio8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                mensajeDeError(e),
                style: const TextStyle(color: colorError),
              ),
              OutlinedButton(
                onPressed: () => ref.invalidate(resumenReporteProvider(_dias)),
                child: const Text('Reintentar'),
              ),
            ],
          ),
          data: (r) => _Contenido(resumen: r),
        ),
      ],
    );
  }
}

class _Contenido extends StatelessWidget {
  final ResumenReporte resumen;
  const _Contenido({required this.resumen});

  @override
  Widget build(BuildContext context) {
    final r = resumen;
    return Wrap(
      spacing: espacio16,
      runSpacing: espacio16,
      children: [
        _Numero('Tickets creados', '${r.creadosEnPeriodo}'),
        _Numero('Tickets cerrados', '${r.cerradosEnPeriodo}'),
        _Numero(
          'Horas promedio hasta el cierre',
          formatoHoras(r.horasPromedioCierre),
        ),
        _Barras('Tickets por estado', filasTickets(r.ticketsPorEstado)),
        _Barras('Equipos por estado', filasEquipos(r.equiposPorEstado)),
        _Barras('Pendientes por prioridad', [
          (
            etiqueta: 'Alta',
            valor: r.pendientesPorPrioridad['alta'] ?? 0,
            color: prioridadAlta,
          ),
          (
            etiqueta: 'Media',
            valor: r.pendientesPorPrioridad['media'] ?? 0,
            color: prioridadMedia,
          ),
          (
            etiqueta: 'Baja',
            valor: r.pendientesPorPrioridad['baja'] ?? 0,
            color: prioridadBaja,
          ),
        ]),
        _Barras('Mantenimientos del periodo', [
          (
            etiqueta: 'Preventivos',
            valor: r.mantenimientosEnPeriodo['preventivo'] ?? 0,
            color: colorPrimario,
          ),
          (
            etiqueta: 'Correctivos',
            valor: r.mantenimientosEnPeriodo['correctivo'] ?? 0,
            color: prioridadMedia,
          ),
        ]),
        _Tarjeta(
          titulo: 'Equipos con más fallas',
          ancho: 520,
          child: r.equiposConMasTickets.isEmpty
              ? const Text(
                  'Ningún equipo tuvo tickets en estos días',
                  style: TextStyle(color: colorTextoSecundario),
                )
              : Column(
                  children: [
                    for (final e in r.equiposConMasTickets)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(e.codigo),
                        subtitle: Text(e.descripcion),
                        trailing: Text(
                          '${e.total}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        onTap: () => context.go('/admin/equipos/${e.id}'),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Tarjeta extends StatelessWidget {
  final String titulo;
  final Widget child;
  final double ancho;
  const _Tarjeta({required this.titulo, required this.child, this.ancho = 300});

  @override
  Widget build(BuildContext context) => Container(
    width: ancho,
    padding: const EdgeInsets.all(espacio24),
    decoration: BoxDecoration(
      color: colorSuperficie,
      border: Border.all(color: colorBorde),
      borderRadius: BorderRadius.circular(radioTarjeta),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: tamano14,
            fontWeight: FontWeight.w500,
            color: colorTextoSecundario,
          ),
        ),
        const SizedBox(height: espacio12),
        child,
      ],
    ),
  );
}

class _Numero extends StatelessWidget {
  final String titulo;
  final String valor;
  const _Numero(this.titulo, this.valor);

  @override
  Widget build(BuildContext context) => _Tarjeta(
    titulo: titulo,
    ancho: 240,
    child: Text(
      valor,
      style: const TextStyle(fontSize: tamano30, fontWeight: FontWeight.w600),
    ),
  );
}

/// Barras horizontales hechas con contenedores (sin paquetes de gráficos).
class _Barras extends StatelessWidget {
  final String titulo;
  final List<FilaBarra> filas;
  const _Barras(this.titulo, this.filas);

  @override
  Widget build(BuildContext context) {
    final maximo = filas.fold<int>(1, (m, f) => f.valor > m ? f.valor : m);
    return _Tarjeta(
      titulo: titulo,
      child: Column(
        children: [
          for (final f in filas)
            Padding(
              padding: const EdgeInsets.only(bottom: espacio12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        f.etiqueta,
                        style: const TextStyle(fontSize: tamano12),
                      ),
                      const Spacer(),
                      Text(
                        '${f.valor}',
                        style: const TextStyle(
                          fontSize: tamano12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: espacio4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(radioPildora),
                    child: LinearProgressIndicator(
                      value: f.valor / maximo,
                      minHeight: 8,
                      color: f.color,
                      backgroundColor: colorHoverFila,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

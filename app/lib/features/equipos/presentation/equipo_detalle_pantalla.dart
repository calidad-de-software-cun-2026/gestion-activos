// Detalle de un equipo en escritorio. Capa: features/equipos/presentation (RF-03, RF-09, RF-10).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../../../shared/widgets/responsivo.dart';
import '../../mantenimientos/presentation/formulario_mantenimiento.dart';
import '../../mantenimientos/presentation/historial_equipo.dart';
import '../../mantenimientos/presentation/mantenimientos_providers.dart';
import '../domain/equipo.dart';
import 'equipos_admin_pantalla.dart';

final equipoDetalleProvider = FutureProvider.family<Equipo, String>(
  (ref, id) => ref.watch(equiposRepoProvider).obtener(id),
);

/// Datos, QR y empleado asignado de un equipo. Ruta `/admin/equipos/:id`.
class EquipoDetallePantalla extends ConsumerWidget {
  final String equipoId;
  const EquipoDetallePantalla({super.key, required this.equipoId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final equipo = ref.watch(equipoDetalleProvider(equipoId));
    return Padding(
      padding: margenPantalla(context),
      child: equipo.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Text(
            mensajeDeError(e),
            style: const TextStyle(color: colorError),
          ),
        ),
        data: (e) => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => context.go('/admin/equipos'),
                icon: const Icon(Icons.arrow_back, size: 18),
                label: const Text('Equipos'),
              ),
              const SizedBox(height: espacio8),
              Row(
                children: [
                  Text(
                    e.codigo,
                    style: const TextStyle(
                      fontSize: tamano24,
                      fontWeight: FontWeight.w600,
                      color: colorTexto,
                    ),
                  ),
                  const SizedBox(width: espacio16),
                  EtiquetaEstado(estado: estadoEquipoATexto(e.estado)),
                ],
              ),
              const SizedBox(height: espacio24),
              Wrap(
                spacing: espacio24,
                runSpacing: espacio24,
                children: [
                  _Tarjeta(
                    titulo: 'Datos',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Dato('Tipo', e.tipo),
                        _Dato('Marca', e.marca),
                        _Dato('Modelo', e.modelo),
                        _Dato('Serial', e.serial),
                        _Dato('Ubicación', e.ubicacion),
                        _Dato('Asignado a', e.asignadoNombre),
                      ],
                    ),
                  ),
                  _Tarjeta(
                    titulo: 'Etiqueta QR',
                    child: Column(
                      children: [
                        QrImageView(
                          data: e.codigo,
                          size: 180,
                          errorCorrectionLevel: QrErrorCorrectLevel.M,
                        ),
                        const SizedBox(height: espacio8),
                        FilledButton(
                          onPressed: () => guardarQrPng(context, ref, e),
                          child: Text(textoGuardarQr),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: espacio32),
              _SeccionHistorial(equipo: e),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  final String titulo;
  final Widget child;
  const _Tarjeta({required this.titulo, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 360,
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
              fontSize: tamano16,
              fontWeight: FontWeight.w600,
              color: colorTexto,
            ),
          ),
          const SizedBox(height: espacio16),
          child,
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  final String etiqueta;
  final String? valor;
  const _Dato(this.etiqueta, this.valor);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: espacio8),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              etiqueta,
              style: const TextStyle(
                fontSize: tamano14,
                color: colorTextoSecundario,
              ),
            ),
          ),
          Expanded(
            child: Text(
              (valor == null || valor!.isEmpty) ? '—' : valor!,
              style: const TextStyle(fontSize: tamano14, color: colorTexto),
            ),
          ),
        ],
      ),
    );
  }
}

/// Historial con registrar, editar y eliminar mantenimientos (solo admin, en escritorio).
class _SeccionHistorial extends ConsumerWidget {
  final Equipo equipo;
  const _SeccionHistorial({required this.equipo});

  Future<void> _editar(BuildContext context, WidgetRef ref, String id) async {
    try {
      final m = await ref.read(mantenimientosRepoProvider).obtener(id);
      if (context.mounted) {
        await mostrarDialogoMantenimiento(
          context,
          equipoId: equipo.id,
          mantenimiento: m,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    }
  }

  Future<void> _eliminar(BuildContext context, WidgetRef ref, String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Eliminar mantenimiento'),
        content: const Text('El registro se borra del historial del equipo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: colorError),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final mensajero = ScaffoldMessenger.of(context);
    try {
      await ref.read(mantenimientosRepoProvider).eliminar(id);
      ref.invalidate(historialEquipoProvider(equipo.id));
      mensajero.showSnackBar(
        const SnackBar(content: Text('Mantenimiento eliminado')),
      );
    } catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deBaja = equipo.estado == EstadoEquipo.dadoDeBaja;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: espacio16,
            runSpacing: espacio8,
            children: [
              const Text(
                'Historial',
                style: TextStyle(
                  fontSize: tamano20,
                  fontWeight: FontWeight.w600,
                  color: colorTexto,
                ),
              ),
              Tooltip(
                message: deBaja
                    ? 'No se registran mantenimientos de equipos dados de baja'
                    : '',
                child: FilledButton.icon(
                  onPressed: deBaja
                      ? null
                      : () => mostrarDialogoMantenimiento(
                          context,
                          equipoId: equipo.id,
                        ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Registrar mantenimiento'),
                ),
              ),
            ],
          ),
          const SizedBox(height: espacio16),
          HistorialEquipo(
            equipoId: equipo.id,
            alTocarTicket: (id) => context.go('/admin/tickets/$id'),
            accionesMantenimiento: (ev) => Padding(
              padding: const EdgeInsets.only(top: espacio8),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => _editar(context, ref, ev.referencia),
                    child: const Text('Editar'),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: colorError),
                    onPressed: () => _eliminar(context, ref, ev.referencia),
                    child: const Text('Eliminar'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

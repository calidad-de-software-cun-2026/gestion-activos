// Detalle de un equipo en escritorio. Capa: features/equipos/presentation (RF-03).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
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
      padding: const EdgeInsets.all(espacio24),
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
                          child: const Text('Guardar PNG'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: espacio24),
              const _Tarjeta(
                titulo: 'Historial',
                child: Text(
                  'Próximamente (Fase 4)',
                  style: TextStyle(color: colorTextoSecundario),
                ),
              ),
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

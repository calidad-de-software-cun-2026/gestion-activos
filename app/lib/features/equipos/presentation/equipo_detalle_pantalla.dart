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
              Wrap(
                spacing: espacio16,
                runSpacing: espacio8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    e.codigo,
                    style: const TextStyle(
                      fontSize: tamano24,
                      fontWeight: FontWeight.w600,
                      color: colorTexto,
                    ),
                  ),
                  EtiquetaEstado(estado: estadoEquipoATexto(e.estado)),
                  OutlinedButton.icon(
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => _DialogoEditarEquipo(
                        equipo: e,
                        ref: ref,
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar datos'),
                  ),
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
                        _Dato('Observaciones', e.observaciones),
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

/// Edita los datos del equipo; el código no se toca (ya está en el QR).
class _DialogoEditarEquipo extends StatefulWidget {
  final Equipo equipo;
  final WidgetRef ref;
  const _DialogoEditarEquipo({required this.equipo, required this.ref});

  @override
  State<_DialogoEditarEquipo> createState() => _DialogoEditarEquipoState();
}

class _DialogoEditarEquipoState extends State<_DialogoEditarEquipo> {
  late String tipoSel;
  late final TextEditingController tipoOtro;
  late final TextEditingController marca;
  late final TextEditingController modelo;
  late final TextEditingController serial;
  late final TextEditingController ubicacion;
  late final TextEditingController observaciones;
  String? error;
  bool cargando = false;

  @override
  void initState() {
    super.initState();
    final e = widget.equipo;
    final enCatalogo = tiposEquipo.contains(e.tipo);
    tipoSel = enCatalogo ? e.tipo : 'Otro';
    tipoOtro = TextEditingController(text: enCatalogo ? '' : e.tipo);
    marca = TextEditingController(text: e.marca ?? '');
    modelo = TextEditingController(text: e.modelo ?? '');
    serial = TextEditingController(text: e.serial ?? '');
    ubicacion = TextEditingController(text: e.ubicacion ?? '');
    observaciones = TextEditingController(text: e.observaciones ?? '');
  }

  @override
  void dispose() {
    tipoOtro.dispose();
    marca.dispose();
    modelo.dispose();
    serial.dispose();
    ubicacion.dispose();
    observaciones.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final tipo = tipoSel == 'Otro' ? tipoOtro.text.trim() : tipoSel;
    if (tipo.isEmpty) {
      setState(() => error = 'Escribe el tipo de equipo');
      return;
    }
    setState(() {
      cargando = true;
      error = null;
    });
    final navigator = Navigator.of(context);
    try {
      await widget.ref.read(equiposRepoProvider).actualizar(widget.equipo.id, {
        'tipo': tipo,
        'marca': marca.text.trim().isEmpty ? null : marca.text.trim(),
        'modelo': modelo.text.trim().isEmpty ? null : modelo.text.trim(),
        'serial': serial.text.trim().isEmpty ? null : serial.text.trim(),
        'ubicacion':
            ubicacion.text.trim().isEmpty ? null : ubicacion.text.trim(),
        'observaciones': observaciones.text.trim().isEmpty
            ? null
            : observaciones.text.trim(),
      });
      widget.ref.invalidate(equiposProvider);
      widget.ref.invalidate(equipoDetalleProvider(widget.equipo.id));
      if (mounted) navigator.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = mensajeDeError(e);
        cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Editar ${widget.equipo.codigo}'),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: tipoSel,
              decoration: const InputDecoration(labelText: 'Tipo de equipo'),
              items: tiposEquipo
                  .map(
                    (t) => DropdownMenuItem<String>(value: t, child: Text(t)),
                  )
                  .toList(),
              onChanged: (v) =>
                  setState(() => tipoSel = v ?? tiposEquipo.first),
            ),
            if (tipoSel == 'Otro')
              TextField(
                controller: tipoOtro,
                decoration: const InputDecoration(labelText: '¿Cuál tipo?'),
              ),
            TextField(
              controller: marca,
              decoration: const InputDecoration(labelText: 'Marca'),
            ),
            TextField(
              controller: modelo,
              decoration: const InputDecoration(labelText: 'Modelo'),
            ),
            TextField(
              controller: serial,
              decoration: const InputDecoration(labelText: 'Serial'),
            ),
            TextField(
              controller: ubicacion,
              decoration: const InputDecoration(labelText: 'Ubicación'),
            ),
            TextField(
              controller: observaciones,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Observaciones (detalles o daños)',
              ),
            ),
            const SizedBox(height: espacio8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'El código ${widget.equipo.codigo} no cambia.',
                style: const TextStyle(
                  fontSize: tamano12,
                  color: colorTextoSecundario,
                ),
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: espacio8),
                child: Text(
                  error!,
                  style: const TextStyle(
                    color: colorError,
                    fontSize: tamano12,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: cargando ? null : _guardar,
        child: const Text('Guardar cambios'),
      ),
    ],
  );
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

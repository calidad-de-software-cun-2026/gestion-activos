// Formulario para registrar o editar un mantenimiento. Capa: features/mantenimientos/presentation (RF-09).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../domain/mantenimiento.dart';
import 'mantenimientos_providers.dart';

/// [elegirTecnico] = true solo para el admin; el técnico registra a su nombre ([tecnicoFijoId]).
/// Con [mantenimiento] edita; sin él, registra uno nuevo en [equipoId].
class FormularioMantenimiento extends ConsumerStatefulWidget {
  final String equipoId;
  final bool elegirTecnico;
  final String? tecnicoFijoId;
  final TipoMantenimiento tipoInicial;
  final Mantenimiento? mantenimiento;
  final VoidCallback alGuardar;
  const FormularioMantenimiento({
    super.key,
    required this.equipoId,
    required this.alGuardar,
    this.elegirTecnico = false,
    this.tecnicoFijoId,
    this.tipoInicial = TipoMantenimiento.preventivo,
    this.mantenimiento,
  });

  @override
  ConsumerState<FormularioMantenimiento> createState() =>
      _FormularioMantenimientoState();
}

class _FormularioMantenimientoState
    extends ConsumerState<FormularioMantenimiento> {
  late String? _tecnicoId =
      widget.mantenimiento?.tecnicoId ?? widget.tecnicoFijoId;
  late TipoMantenimiento _tipo =
      widget.mantenimiento?.tipo ?? widget.tipoInicial;
  late DateTime _fecha = widget.mantenimiento != null
      ? fechaDesdeBd(widget.mantenimiento!.fecha)
      : DateTime.now();
  late final _observaciones = TextEditingController(
    text: widget.mantenimiento?.observaciones ?? '',
  );
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _observaciones.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(hoy.year - 5),
      lastDate: hoy,
    );
    if (elegida != null && mounted) setState(() => _fecha = elegida);
  }

  Future<void> _guardar() async {
    final tecnico = _tecnicoId;
    final error = tecnico == null
        ? 'Selecciona el técnico responsable'
        : validarMantenimiento(
            fecha: _fecha,
            observaciones: _observaciones.text,
          );
    if (error != null) return setState(() => _error = error);
    setState(() {
      _guardando = true;
      _error = null;
    });
    final repo = ref.read(mantenimientosRepoProvider);
    try {
      final m = widget.mantenimiento;
      if (m == null) {
        await repo.registrar(
          equipoId: widget.equipoId,
          tecnicoId: tecnico!,
          tipo: _tipo,
          fecha: _fecha,
          observaciones: _observaciones.text,
        );
      } else {
        await repo.editar(
          m.id,
          tecnicoId: tecnico!,
          tipo: _tipo,
          fecha: _fecha,
          observaciones: _observaciones.text,
        );
      }
      ref.invalidate(historialEquipoProvider(widget.equipoId));
      ref.invalidate(misMantenimientosProvider);
      widget.alGuardar();
    } catch (e) {
      if (mounted) setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.elegirTecnico) ...[
          ref
              .watch(tecnicosActivosProvider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text(
                  mensajeDeError(e),
                  style: const TextStyle(color: colorError),
                ),
                data: (tecnicos) => DropdownButtonFormField<String>(
                  initialValue: tecnicos.any((t) => t.id == _tecnicoId)
                      ? _tecnicoId
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Técnico responsable',
                  ),
                  items: [
                    for (final t in tecnicos)
                      DropdownMenuItem(value: t.id, child: Text(t.nombre)),
                  ],
                  onChanged: (v) => setState(() => _tecnicoId = v),
                ),
              ),
          const SizedBox(height: espacio16),
        ],
        SegmentedButton<TipoMantenimiento>(
          showSelectedIcon: false,
          segments: [
            for (final t in TipoMantenimiento.values)
              ButtonSegment(value: t, label: Text(t.etiqueta)),
          ],
          selected: {_tipo},
          onSelectionChanged: (s) => setState(() => _tipo = s.first),
        ),
        const SizedBox(height: espacio16),
        OutlinedButton.icon(
          onPressed: _elegirFecha,
          icon: const Icon(Icons.event, size: 18),
          label: Text('Fecha: ${fechaDia(fechaParaBd(_fecha))}'),
        ),
        const SizedBox(height: espacio16),
        TextField(
          controller: _observaciones,
          maxLines: 4,
          maxLength: maxObservaciones,
          decoration: const InputDecoration(
            labelText: 'Observaciones (opcional)',
            alignLabelWithHint: true,
          ),
        ),
        if (_error != null) ...[
          Text(_error!, style: const TextStyle(color: colorError)),
          const SizedBox(height: espacio12),
        ],
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: _guardando
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }
}

/// Diálogo de escritorio (admin) para registrar o editar. Devuelve true si guardó.
Future<bool> mostrarDialogoMantenimiento(
  BuildContext context, {
  required String equipoId,
  Mantenimiento? mantenimiento,
}) async {
  final guardado = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(
        mantenimiento == null
            ? 'Registrar mantenimiento'
            : 'Editar mantenimiento',
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: FormularioMantenimiento(
            equipoId: equipoId,
            mantenimiento: mantenimiento,
            elegirTecnico: true,
            alGuardar: () => Navigator.pop(c, true),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancelar'),
        ),
      ],
    ),
  );
  return guardado ?? false;
}

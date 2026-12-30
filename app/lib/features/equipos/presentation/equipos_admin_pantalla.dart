// Pantalla admin de equipos: tabla en escritorio y tarjetas en el celular.
// Capa: features/equipos/presentation (RF-03/RF-04).
import 'dart:io';
import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/plataforma.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/etiqueta_estado.dart';
import '../../../shared/widgets/menu_acciones.dart';
import '../../../shared/widgets/responsivo.dart';
import '../../../shared/widgets/tabla_con_acciones.dart';
import '../data/equipos_repositorio.dart';
import '../domain/equipo.dart';

final equiposRepoProvider = Provider(
  (ref) => EquiposRepositorio(
    Supabase.instance.client,
    ClienteApi(Supabase.instance.client),
  ),
);
final equiposProvider = FutureProvider<List<Equipo>>(
  (ref) => ref.watch(equiposRepoProvider).listar(),
);

class EquiposAdminPantalla extends ConsumerWidget {
  const EquiposAdminPantalla({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final equipos = ref.watch(equiposProvider);
    return Padding(
      padding: margenPantalla(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Equipos',
                  style: TextStyle(
                    fontSize: tamano24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => _DialogoCrear(ref: ref),
                ),
                child: const Text('Nuevo equipo'),
              ),
            ],
          ),
          const SizedBox(height: espacio16),
          Expanded(
            child: equipos.when(
              data: (lista) => _Tabla(lista: lista),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text(
                mensajeDeError(e),
                style: const TextStyle(color: colorError),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tabla extends ConsumerWidget {
  final List<Equipo> lista;
  const _Tabla({required this.lista});

  /// Las mismas opciones en la tabla y en las tarjetas.
  Widget _menu(BuildContext context, WidgetRef ref, Equipo e) {
    final deBaja = e.estado == EstadoEquipo.dadoDeBaja;
    final enMantenimiento = e.estado == EstadoEquipo.enMantenimiento;
    return MenuAcciones(
      nombre: e.codigo,
      acciones: [
        AccionMenu(
          etiqueta: 'Ver detalle',
          icono: Icons.visibility_outlined,
          alElegir: () => context.go('/admin/equipos/${e.id}'),
        ),
        AccionMenu(
          etiqueta: 'Ver QR',
          icono: Icons.qr_code,
          alElegir: () => showDialog(
            context: context,
            builder: (_) => _DialogoQr(equipo: e, ref: ref),
          ),
        ),
        if (!deBaja)
          AccionMenu(
            etiqueta: 'Asignar',
            icono: Icons.person_add_alt_outlined,
            alElegir: () => showDialog(
              context: context,
              builder: (_) => _DialogoAsignar(equipo: e, ref: ref),
            ),
          ),
        if (e.asignadoA != null)
          AccionMenu(
            etiqueta: 'Devolver',
            icono: Icons.undo,
            alElegir: () => _accion(context, ref, e, {
              'estado': 'disponible',
              'asignado_a': null,
            }, '¿Devolver ${e.codigo} y marcarlo disponible?'),
          ),
        if (!deBaja && !enMantenimiento)
          AccionMenu(
            etiqueta: 'Enviar a mantenimiento',
            icono: Icons.build_outlined,
            alElegir: () => _accion(context, ref, e, {
              'estado': 'en_mantenimiento',
            }, '¿Enviar ${e.codigo} a mantenimiento?'),
          ),
        if (enMantenimiento)
          AccionMenu(
            etiqueta: 'Marcar disponible',
            icono: Icons.check_circle_outline,
            alElegir: () => _accion(context, ref, e, {
              'estado': 'disponible',
            }, '¿Marcar ${e.codigo} como disponible?'),
          ),
        if (!deBaja && e.estado != EstadoEquipo.asignado)
          AccionMenu(
            etiqueta: 'Dar de baja',
            icono: Icons.cancel_outlined,
            peligro: true,
            alElegir: () => _accion(
              context,
              ref,
              e,
              {'estado': 'dado_de_baja', 'asignado_a': null},
              '¿Dar de baja ${e.codigo}? Sus tickets abiertos se cerrarán automáticamente.',
            ),
          ),
      ],
    );
  }

  String _marcaModelo(Equipo e) => [
    e.marca,
    e.modelo,
  ].whereType<String>().where((s) => s.isNotEmpty).join(' ');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (esAngosto(context)) {
      if (lista.isEmpty) {
        return const Center(
          child: Text(
            'Aún no hay equipos',
            style: TextStyle(color: colorTextoSecundario),
          ),
        );
      }
      return ListView.separated(
        itemCount: lista.length,
        separatorBuilder: (_, _) => const SizedBox(height: espacio12),
        itemBuilder: (context, i) {
          final e = lista[i];
          return Material(
            color: colorSuperficie,
            shape: RoundedRectangleBorder(
              side: const BorderSide(color: colorBorde),
              borderRadius: BorderRadius.circular(radioTarjeta),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.go('/admin/equipos/${e.id}'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  espacio16,
                  espacio8,
                  espacio8,
                  espacio16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.codigo,
                            style: const TextStyle(
                              fontSize: tamano16,
                              fontWeight: FontWeight.w600,
                              color: colorPrimario,
                            ),
                          ),
                        ),
                        EtiquetaEstado(estado: estadoEquipoATexto(e.estado)),
                        _menu(context, ref, e),
                      ],
                    ),
                    const SizedBox(height: espacio4),
                    Text(
                      [
                        e.tipo,
                        _marcaModelo(e),
                      ].where((s) => s.isNotEmpty).join(' · '),
                      style: const TextStyle(color: colorTextoSecundario),
                    ),
                    if (e.asignadoNombre != null)
                      Text(
                        'Asignado a ${e.asignadoNombre}',
                        style: const TextStyle(fontSize: tamano12),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    }
    return TablaConAcciones(
      columnas: const [
        'CÓDIGO',
        'TIPO',
        'MARCA/MODELO',
        'ESTADO',
        'ASIGNADO A',
      ],
      filas: [
        for (final e in lista)
          FilaConAcciones(
            celdas: [
              DataCell(
                Text(
                  e.codigo,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    color: colorPrimario,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                onTap: () => context.go('/admin/equipos/${e.id}'),
              ),
              DataCell(Text(e.tipo)),
              DataCell(Text(_marcaModelo(e))),
              DataCell(EtiquetaEstado(estado: estadoEquipoATexto(e.estado))),
              DataCell(Text(e.asignadoNombre ?? '—')),
            ],
            menu: _menu(context, ref, e),
          ),
      ],
    );
  }

  Future<void> _accion(
    BuildContext context,
    WidgetRef ref,
    Equipo e,
    Map<String, dynamic> datos,
    String msg,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Confirmar'),
        content: Text(msg),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (ok != true) {
      return;
    }
    try {
      await ref.read(equiposRepoProvider).actualizar(e.id, datos);
      ref.invalidate(equiposProvider);
    } catch (err) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensajeDeError(err))));
      }
    }
  }
}

class _DialogoCrear extends StatefulWidget {
  final WidgetRef ref;
  const _DialogoCrear({required this.ref});
  @override
  State<_DialogoCrear> createState() => _DialogoCrearState();
}

class _DialogoCrearState extends State<_DialogoCrear> {
  String tipoSel = tiposEquipo.first;
  final tipoOtro = TextEditingController();
  final marca = TextEditingController();
  final modelo = TextEditingController();
  final serial = TextEditingController();
  final ubicacion = TextEditingController();
  String? error;
  bool cargando = false;
  @override
  void dispose() {
    tipoOtro.dispose();
    marca.dispose();
    modelo.dispose();
    serial.dispose();
    ubicacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nuevo equipo'),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: tipoSel,
            decoration: const InputDecoration(labelText: 'Tipo de equipo'),
            items: tiposEquipo
                .map((t) => DropdownMenuItem<String>(value: t, child: Text(t)))
                .toList(),
            onChanged: (v) => setState(() => tipoSel = v ?? tiposEquipo.first),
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
          const SizedBox(height: espacio8),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'El código se genera automáticamente.',
              style: TextStyle(fontSize: tamano12, color: colorTextoSecundario),
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: espacio8),
              child: Text(
                error!,
                style: const TextStyle(color: colorError, fontSize: tamano12),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: cargando ? null : _guardar,
        child: const Text('Guardar'),
      ),
    ],
  );
  Future<void> _guardar() async {
    setState(() {
      cargando = true;
      error = null;
    });
    final tipo = tipoSel == 'Otro' ? tipoOtro.text.trim() : tipoSel;
    if (tipo.isEmpty) {
      setState(() {
        error = 'Escribe el tipo de equipo';
        cargando = false;
      });
      return;
    }
    final navigator = Navigator.of(context);
    try {
      final eq = await widget.ref
          .read(equiposRepoProvider)
          .crear(
            tipo: tipo,
            marca: marca.text,
            modelo: modelo.text,
            serial: serial.text,
            ubicacion: ubicacion.text,
          );
      widget.ref.invalidate(equiposProvider);
      if (!mounted) return;
      navigator.pop();
      showDialog(
        context: navigator.context,
        builder: (_) => _DialogoQr(equipo: eq, ref: widget.ref),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = mensajeDeError(e);
        cargando = false;
      });
    }
  }
}

class _DialogoAsignar extends StatefulWidget {
  final Equipo equipo;
  final WidgetRef ref;
  const _DialogoAsignar({required this.equipo, required this.ref});
  @override
  State<_DialogoAsignar> createState() => _DialogoAsignarState();
}

class _DialogoAsignarState extends State<_DialogoAsignar> {
  late final Future<List<Map<String, dynamic>>> _empleados;
  String? empleadoId;
  String? error;
  bool cargando = false;

  @override
  void initState() {
    super.initState();
    _empleados = widget.ref.read(equiposRepoProvider).empleadosActivos();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Asignar equipo'),
      content: FutureBuilder<List<Map<String, dynamic>>>(
        future: _empleados,
        builder: (c, snap) {
          if (!snap.hasData) {
            return const SizedBox(
              height: 80,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final emps = snap.data!;
          return SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: empleadoId,
                  decoration: const InputDecoration(
                    labelText: 'Empleado activo',
                  ),
                  items: emps
                      .map(
                        (e) => DropdownMenuItem(
                          value: e['id'] as String,
                          child: Text(e['nombre'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => empleadoId = v),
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
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: cargando || empleadoId == null ? null : _guardar,
          child: const Text('Asignar'),
        ),
      ],
    );
  }

  Future<void> _guardar() async {
    setState(() {
      cargando = true;
      error = null;
    });
    try {
      await widget.ref.read(equiposRepoProvider).actualizar(widget.equipo.id, {
        'asignado_a': empleadoId,
        'estado': 'asignado',
      });
      widget.ref.invalidate(equiposProvider);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = mensajeDeError(e);
        cargando = false;
      });
    }
  }
}

class _DialogoQr extends StatelessWidget {
  final Equipo equipo;
  final WidgetRef ref;
  const _DialogoQr({required this.equipo, required this.ref});
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('QR ${equipo.codigo}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(espacio16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: colorBorde),
              borderRadius: BorderRadius.circular(radioControl),
            ),
            child: QrImageView(
              data: equipo.codigo,
              size: 220,
              errorCorrectionLevel: QrErrorCorrectLevel.M,
            ),
          ),
          const SizedBox(height: espacio8),
          Text(
            equipo.codigo,
            style: const TextStyle(
              fontSize: tamano16,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            equipo.tipo,
            style: const TextStyle(
              fontSize: tamano12,
              color: colorTextoSecundario,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
        FilledButton(
          onPressed: () => guardarQrPng(context, ref, equipo),
          child: Text(textoGuardarQr),
        ),
      ],
    );
  }
}

/// Texto del botón: en el celular no hay "Guardar como", se comparte.
String get textoGuardarQr =>
    esPlataformaEscritorio() ? 'Guardar PNG' : 'Compartir QR';

/// Descarga el PNG del backend (RF-03).
/// - Escritorio: lo guarda donde elija el admin.
/// - Celular: abre el menú de compartir (WhatsApp, Drive, imprimir...).
/// Usada por el diálogo QR y por el detalle del equipo.
Future<void> guardarQrPng(
  BuildContext context,
  WidgetRef ref,
  Equipo equipo,
) async {
  try {
    final bytes = await ref.read(equiposRepoProvider).qrPng(equipo.id);
    if (!esPlataformaEscritorio()) {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(Uint8List.fromList(bytes), mimeType: 'image/png'),
          ],
          fileNameOverrides: ['${equipo.codigo}.png'],
          title: 'QR ${equipo.codigo}',
        ),
      );
      return;
    }
    final loc = await getSaveLocation(
      suggestedName: '${equipo.codigo}.png',
      acceptedTypeGroups: const [
        XTypeGroup(label: 'PNG', extensions: ['png']),
      ],
    );
    if (loc == null) {
      return;
    }
    await File(loc.path).writeAsBytes(bytes);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('QR guardado')));
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
    }
  }
}

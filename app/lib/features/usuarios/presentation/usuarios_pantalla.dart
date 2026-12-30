// Pantalla de usuarios admin escritorio. Capa: features/usuarios/presentation (RF-02).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/api/cliente_api.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/menu_acciones.dart';
import '../../../shared/widgets/responsivo.dart';
import '../../../shared/widgets/tabla_con_acciones.dart';
import '../../auth/presentation/sesion_provider.dart';
import '../data/usuarios_repositorio.dart';
import '../domain/usuario.dart';

final usuariosRepoProvider = Provider(
  (ref) => UsuariosRepositorio(ClienteApi(Supabase.instance.client)),
);
final usuariosProvider = FutureProvider<List<Usuario>>(
  (ref) => ref.watch(usuariosRepoProvider).listar(),
);

class UsuariosPantalla extends ConsumerWidget {
  const UsuariosPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuarios = ref.watch(usuariosProvider);
    final miId = ref.watch(sesionControllerProvider).perfil?.id;
    return Padding(
      padding: margenPantalla(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Usuarios',
                  style: TextStyle(
                    fontSize: tamano24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => _abrirCrear(context, ref),
                child: const Text('Nuevo usuario'),
              ),
            ],
          ),
          const SizedBox(height: espacio16),
          Expanded(
            child: usuarios.when(
              data: (lista) => _Tabla(lista: lista, miId: miId),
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

  Future<void> _abrirCrear(BuildContext context, WidgetRef ref) async {
    final miId = ref.read(sesionControllerProvider).perfil?.id;
    await showDialog(
      context: context,
      builder: (_) => _DialogoUsuario(ref: ref, miId: miId),
    );
  }
}

class _Tabla extends ConsumerWidget {
  final List<Usuario> lista;
  final String? miId;
  const _Tabla({required this.lista, required this.miId});

  /// Las mismas opciones en la tabla y en las tarjetas.
  Widget _menu(BuildContext context, WidgetRef ref, Usuario u) => MenuAcciones(
    nombre: u.nombre,
    acciones: [
      AccionMenu(
        etiqueta: 'Editar',
        icono: Icons.edit_outlined,
        alElegir: () => showDialog(
          context: context,
          builder: (_) => _DialogoUsuario(ref: ref, usuario: u, miId: miId),
        ),
      ),
      if (u.id != miId && !u.activo)
        AccionMenu(
          etiqueta: 'Activar',
          icono: Icons.check_circle_outline,
          alElegir: () => _toggle(context, ref, u),
        ),
      if (u.id != miId && u.activo) ...[
        AccionMenu(
          etiqueta: 'Restablecer clave',
          icono: Icons.key_outlined,
          alElegir: () => showDialog(
            context: context,
            builder: (_) => _DialogoRestablecerContrasena(ref: ref, usuario: u),
          ),
        ),
        AccionMenu(
          etiqueta: 'Desactivar',
          icono: Icons.block,
          peligro: true,
          alElegir: () => _toggle(context, ref, u),
        ),
      ],
    ],
  );

  Widget _estado(Usuario u) => Text(
    u.activo ? 'Activo' : 'Inactivo',
    style: TextStyle(
      color: u.activo ? equipoDisponibleTexto : colorTextoSecundario,
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (esAngosto(context)) {
      return ListView.separated(
        itemCount: lista.length,
        separatorBuilder: (_, _) => const SizedBox(height: espacio12),
        itemBuilder: (context, i) {
          final u = lista[i];
          return Container(
            padding: const EdgeInsets.fromLTRB(
              espacio16,
              espacio8,
              espacio8,
              espacio16,
            ),
            decoration: BoxDecoration(
              color: colorSuperficie,
              border: Border.all(color: colorBorde),
              borderRadius: BorderRadius.circular(radioTarjeta),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        u.nombre + (u.id == miId ? ' (tú)' : ''),
                        style: const TextStyle(
                          fontSize: tamano16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    _estado(u),
                    _menu(context, ref, u),
                  ],
                ),
                const SizedBox(height: espacio4),
                Text(
                  '${u.correo} · ${u.rol}',
                  style: const TextStyle(color: colorTextoSecundario),
                ),
              ],
            ),
          );
        },
      );
    }
    return TablaConAcciones(
      columnas: const ['NOMBRE', 'CORREO', 'ROL', 'ESTADO'],
      filas: [
        for (final u in lista)
          FilaConAcciones(
            celdas: [
              DataCell(Text(u.nombre + (u.id == miId ? ' (tú)' : ''))),
              DataCell(Text(u.correo)),
              DataCell(Text(u.rol)),
              DataCell(_estado(u)),
            ],
            menu: _menu(context, ref, u),
          ),
      ],
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, Usuario u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(u.activo ? 'Desactivar usuario' : 'Activar usuario'),
        content: Text('¿Confirmar para ${u.nombre}?'),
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
      final repo = ref.read(usuariosRepoProvider);
      if (u.activo) {
        await repo.desactivar(u.id);
      } else {
        await repo.activar(u.id);
      }
      ref.invalidate(usuariosProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    }
  }
}

class _DialogoUsuario extends StatefulWidget {
  final WidgetRef ref;
  final Usuario? usuario;
  final String? miId;
  const _DialogoUsuario({required this.ref, this.usuario, required this.miId});
  @override
  State<_DialogoUsuario> createState() => _DialogoUsuarioState();
}

class _DialogoUsuarioState extends State<_DialogoUsuario> {
  late final TextEditingController nombre = TextEditingController(
    text: widget.usuario?.nombre ?? '',
  );
  late final TextEditingController correo = TextEditingController(
    text: widget.usuario?.correo ?? '',
  );
  late final TextEditingController contrasena = TextEditingController(
    text: 'Temp12345678!',
  );
  late String rol = widget.usuario?.rol ?? 'empleado';
  bool cargando = false;
  String? error;

  @override
  void dispose() {
    nombre.dispose();
    correo.dispose();
    contrasena.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final crear = widget.usuario == null;
    final soyYo = widget.usuario?.id == widget.miId;
    return AlertDialog(
      title: Text(crear ? 'Nuevo usuario' : 'Editar usuario'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombre,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            const SizedBox(height: espacio12),
            if (crear)
              TextField(
                controller: correo,
                decoration: const InputDecoration(labelText: 'Correo'),
              ),
            if (crear) const SizedBox(height: espacio12),
            DropdownButtonFormField<String>(
              // ignore: deprecated_member_use
              value: rol,
              decoration: const InputDecoration(labelText: 'Rol'),
              items: const [
                DropdownMenuItem(value: 'admin', child: Text('Administrador')),
                DropdownMenuItem(value: 'tecnico', child: Text('Técnico')),
                DropdownMenuItem(value: 'empleado', child: Text('Empleado')),
              ],
              onChanged: soyYo ? null : (v) => setState(() => rol = v ?? rol),
            ),
            if (crear) const SizedBox(height: espacio12),
            if (crear)
              TextField(
                controller: contrasena,
                decoration: const InputDecoration(
                  labelText: 'Contraseña temporal',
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
  }

  Future<void> _guardar() async {
    setState(() {
      cargando = true;
      error = null;
    });
    try {
      final repo = widget.ref.read(usuariosRepoProvider);
      if (widget.usuario == null) {
        if (contrasena.text.length < 12) {
          setState(() {
            error = 'La contraseña debe tener al menos 12 caracteres';
            cargando = false;
          });
          return;
        }
        await repo.crear(
          nombre: nombre.text.trim(),
          correo: correo.text.trim(),
          rol: rol,
          contrasena: contrasena.text,
        );
      } else {
        await repo.actualizar(
          widget.usuario!.id,
          nombre: nombre.text.trim(),
          rol: rol,
        );
      }
      widget.ref.invalidate(usuariosProvider);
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

class _DialogoRestablecerContrasena extends StatefulWidget {
  final WidgetRef ref;
  final Usuario usuario;
  const _DialogoRestablecerContrasena({
    required this.ref,
    required this.usuario,
  });
  @override
  State<_DialogoRestablecerContrasena> createState() =>
      _DialogoRestablecerContrasenaState();
}

class _DialogoRestablecerContrasenaState
    extends State<_DialogoRestablecerContrasena> {
  bool cargando = false;
  String? contrasenaTemporal;

  @override
  Widget build(BuildContext context) {
    if (contrasenaTemporal != null) {
      return _pasoResultado(context);
    }
    return _pasoConfirmacion(context);
  }

  Widget _pasoConfirmacion(BuildContext context) {
    return AlertDialog(
      title: const Text('Restablecer contraseña'),
      content: Text(
        '¿Restablecer la contraseña de ${widget.usuario.nombre}? '
        'Se generará una contraseña temporal que deberás comunicarle.',
      ),
      actions: [
        TextButton(
          onPressed: cargando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: cargando ? null : _restablecer,
          child: Text(cargando ? 'Restableciendo…' : 'Restablecer'),
        ),
      ],
    );
  }

  Widget _pasoResultado(BuildContext context) {
    return AlertDialog(
      title: const Text('Contraseña restablecida'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Comunica esta contraseña al usuario. Al ingresar, el sistema le pedirá cambiarla.',
              style: TextStyle(color: colorTextoSecundario, fontSize: tamano14),
            ),
            const SizedBox(height: espacio12),
            const Text(
              'Contraseña temporal',
              style: TextStyle(fontSize: tamano14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: espacio4),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    contrasenaTemporal!,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: tamano14,
                      color: colorTexto,
                    ),
                  ),
                ),
                const SizedBox(width: espacio8),
                TextButton(
                  onPressed: () async {
                    await _copiar(context);
                  },
                  child: const Text('Copiar'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }

  Future<void> _copiar(BuildContext context) async {
    if (!context.mounted) return;
    try {
      await Clipboard.setData(ClipboardData(text: contrasenaTemporal!));
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Contraseña copiada')));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo copiar al portapapeles')),
      );
    }
  }

  Future<void> _restablecer() async {
    setState(() => cargando = true);
    try {
      final repo = widget.ref.read(usuariosRepoProvider);
      final nueva = await repo.restablecerContrasena(widget.usuario.id);
      if (!mounted) return;
      setState(() {
        contrasenaTemporal = nueva;
        cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => cargando = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
    }
  }
}

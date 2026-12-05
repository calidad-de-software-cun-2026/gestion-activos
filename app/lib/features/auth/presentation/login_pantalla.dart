// Pantalla de login Flutter.
// Capa: features/auth/presentation; usada en ruta /login (RF-01).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/tema/tokens.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errores/mensaje_error.dart';
import 'sesion_provider.dart';

/// Formulario de inicio de sesión. Usado por empleados/técnicos/admin (RF-01).
class LoginPantalla extends ConsumerStatefulWidget {
  /// Crea pantalla de login. Usada por router.
  const LoginPantalla({super.key});

  @override
  ConsumerState<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends ConsumerState<LoginPantalla> {
  final _formKey = GlobalKey<FormState>();
  final _correoCtrl = TextEditingController();
  final _contrasenaCtrl = TextEditingController();
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _correoCtrl.dispose();
    _contrasenaCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final valido = _formKey.currentState?.validate() ?? false;
    if (!valido) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref
          .read(sesionControllerProvider.notifier)
          .iniciarSesion(_correoCtrl.text.trim(), _contrasenaCtrl.text);
    } on AuthApiException catch (e) {
      // Solo las credenciales malas dicen "incorrectos"; lo demás muestra su causa real.
      setState(
        () => _error = e.code == 'invalid_credentials'
            ? 'Correo o contraseña incorrectos'
            : 'No se pudo iniciar sesión (${e.code ?? e.statusCode}).',
      );
    } catch (e) {
      setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(sesionControllerProvider);
    final ancho = MediaQuery.of(context).size.width;
    final esEscritorio = ancho >= 700;
    final mensaje = _error ?? estado.mensaje;

    final contenido = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Gestión de Activos',
            style: TextStyle(
              fontSize: tamano20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              color: colorTexto,
            ),
          ),
          const SizedBox(height: espacio4),
          Text(
            esEscritorio
                ? 'Panel del administrador'
                : 'Reporta y atiende fallas de equipos',
            style: const TextStyle(
              fontSize: tamano14,
              color: colorTextoSecundario,
            ),
          ),
          const SizedBox(height: espacio24),
          TextFormField(
            controller: _correoCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo'),
            validator: (v) {
              final valor = v?.trim() ?? '';
              if (valor.isEmpty || !valor.contains('@')) {
                return 'Ingresa un correo válido';
              }
              return null;
            },
          ),
          const SizedBox(height: espacio16),
          TextFormField(
            controller: _contrasenaCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Contraseña'),
            validator: (v) => (v == null || v.isEmpty)
                ? 'La contraseña es obligatoria'
                : null,
          ),
          if (mensaje != null) ...[
            const SizedBox(height: espacio12),
            Text(
              mensaje,
              style: const TextStyle(color: colorError, fontSize: tamano14),
            ),
          ],
          const SizedBox(height: espacio24),
          ElevatedButton(
            onPressed: _cargando ? null : _enviar,
            child: Text(_cargando ? 'Ingresando...' : 'Iniciar sesión'),
          ),
        ],
      ),
    );

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(espacio24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: esEscritorio ? 400 : double.infinity,
            ),
            child: esEscritorio
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(espacio32),
                      child: contenido,
                    ),
                  )
                : contenido,
          ),
        ),
      ),
    );
  }
}

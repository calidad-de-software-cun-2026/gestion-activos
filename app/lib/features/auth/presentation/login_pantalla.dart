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
  bool _verContrasena = false;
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
      if (!mounted) return;
      // Solo las credenciales malas dicen "incorrectos"; lo demás muestra su causa real.
      setState(
        () => _error = e.code == 'invalid_credentials'
            ? 'Correo o contraseña incorrectos'
            : 'No se pudo iniciar sesión (${e.code ?? e.statusCode}).',
      );
    } catch (e) {
      if (!mounted) return;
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
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [colorPrimario, colorPrimarioHover],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: espacio24),
          const Text(
            'Gestión de Activos',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.7,
              height: 1.2,
              color: colorTexto,
            ),
          ),
          const SizedBox(height: espacio8),
          Text(
            esEscritorio
                ? 'Panel del administrador'
                : 'Reporta y atiende fallas de equipos',
            style: const TextStyle(
              fontSize: tamano14,
              color: colorTextoSecundario,
            ),
          ),
          const SizedBox(height: espacio32),
          const SizedBox(height: espacio24),
          TextFormField(
            controller: _correoCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Correo',
              prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
            ),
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
            obscureText: !_verContrasena,
            decoration: InputDecoration(
              labelText: 'Contraseña',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: _verContrasena
                    ? 'Ocultar contraseña'
                    : 'Mostrar contraseña',
                onPressed: () =>
                    setState(() => _verContrasena = !_verContrasena),
                icon: Icon(
                  _verContrasena
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
              ),
            ),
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
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [colorPrimarioSuave, colorFondoPagina],
            begin: Alignment.topCenter,
            end: Alignment.center,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(espacio24),
              // Entrada suave: aparece y sube un poco.
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, t, hijo) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, 16 * (1 - t)),
                    child: hijo,
                  ),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: esEscritorio ? 420 : double.infinity,
                  ),
                  child: esEscritorio
                      ? Container(
                          padding: const EdgeInsets.all(40),
                          decoration: BoxDecoration(
                            color: colorSuperficie,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: colorBorde),
                            boxShadow: sombraFlotante,
                          ),
                          child: contenido,
                        )
                      : contenido,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

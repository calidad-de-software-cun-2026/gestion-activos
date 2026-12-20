// Pantalla de cambio de contraseña obligatorio al primer ingreso.
// Capa: features/auth/presentation; usada en /cambiar-contrasena.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import 'sesion_provider.dart';

/// Pide una contraseña propia antes de dejar entrar. Usada por el router.
class CambiarContrasenaPantalla extends ConsumerStatefulWidget {
  /// Crea la pantalla. Usada por router.
  const CambiarContrasenaPantalla({super.key});

  @override
  ConsumerState<CambiarContrasenaPantalla> createState() =>
      _CambiarContrasenaPantallaState();
}

class _CambiarContrasenaPantallaState
    extends ConsumerState<CambiarContrasenaPantalla> {
  final _formKey = GlobalKey<FormState>();
  final _nuevaCtrl = TextEditingController();
  final _repetirCtrl = TextEditingController();
  bool _cargando = false;
  bool _ver = false;
  String? _error;

  @override
  void dispose() {
    _nuevaCtrl.dispose();
    _repetirCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref
          .read(sesionControllerProvider.notifier)
          .cambiarContrasenaObligatoria(_nuevaCtrl.text);
      // El router redirige solo cuando el perfil pierde la marca pendiente.
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = mensajeDeError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.of(context).size.width;
    final esEscritorio = ancho >= 700;

    final contenido = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Cambia tu contraseña',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.7,
              height: 1.2,
              color: colorTexto,
            ),
          ),
          const SizedBox(height: espacio8),
          const Text(
            'Es tu primer ingreso. Define una contraseña propia para continuar.',
            style: TextStyle(fontSize: tamano14, color: colorTextoSecundario),
          ),
          const SizedBox(height: espacio24),
          TextFormField(
            controller: _nuevaCtrl,
            obscureText: !_ver,
            decoration: InputDecoration(
              labelText: 'Contraseña nueva',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: _ver ? 'Ocultar contraseña' : 'Mostrar contraseña',
                onPressed: () => setState(() => _ver = !_ver),
                icon: Icon(
                  _ver
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
              ),
            ),
            validator: (v) => (v == null || v.length < 12)
                ? 'Usa al menos 12 caracteres'
                : null,
          ),
          const SizedBox(height: espacio16),
          TextFormField(
            controller: _repetirCtrl,
            obscureText: !_ver,
            decoration: const InputDecoration(
              labelText: 'Repite la contraseña',
              prefixIcon: Icon(Icons.lock_reset_rounded, size: 20),
            ),
            validator: (v) => v != _nuevaCtrl.text
                ? 'Las contraseñas no coinciden'
                : null,
          ),
          if (_error != null) ...[
            const SizedBox(height: espacio12),
            Text(
              _error!,
              style: const TextStyle(color: colorError, fontSize: tamano14),
            ),
          ],
          const SizedBox(height: espacio24),
          ElevatedButton(
            onPressed: _cargando ? null : _enviar,
            child: Text(_cargando ? 'Guardando...' : 'Guardar contraseña'),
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
    );
  }
}

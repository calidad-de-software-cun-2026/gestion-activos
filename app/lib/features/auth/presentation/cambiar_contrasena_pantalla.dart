// Pantalla de cambio de contraseña obligatorio al primer ingreso.
// Capa: features/auth/presentation; usada en /cambiar-contrasena.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errores/mensaje_error.dart';
import '../../../core/tema/tokens.dart';
import '../../../shared/widgets/indicador_contrasena.dart';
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
  bool _verNueva = false;
  bool _verRepetir = false;
  String? _error;

  /// Contraseña nueva observada en tiempo real para el indicador.
  String _valorNueva = '';

  @override
  void initState() {
    super.initState();
    _nuevaCtrl.addListener(() {
      setState(() => _valorNueva = _nuevaCtrl.text);
    });
  }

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

  /// Validador del campo contraseña nueva.
  String? _validarNueva(String? v) {
    if (v == null || v.length < 12) return 'Usa al menos 12 caracteres';
    if (!contrasenaEsValida(v)) {
      return 'La contraseña no cumple todos los requisitos de seguridad';
    }
    return null;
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

          // Campo contraseña nueva
          TextFormField(
            controller: _nuevaCtrl,
            obscureText: !_verNueva,
            decoration: InputDecoration(
              labelText: 'Contraseña nueva',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: _verNueva ? 'Ocultar contraseña' : 'Mostrar contraseña',
                onPressed: () => setState(() => _verNueva = !_verNueva),
                icon: Icon(
                  _verNueva
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
              ),
            ),
            validator: _validarNueva,
          ),

          // Indicador de requisitos
          IndicadorContrasena(contrasena: _valorNueva),

          const SizedBox(height: espacio16),

          // Campo repetir contraseña
          TextFormField(
            controller: _repetirCtrl,
            obscureText: !_verRepetir,
            decoration: InputDecoration(
              labelText: 'Repite la contraseña',
              prefixIcon: const Icon(Icons.lock_reset_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip:
                    _verRepetir ? 'Ocultar contraseña' : 'Mostrar contraseña',
                onPressed: () => setState(() => _verRepetir = !_verRepetir),
                icon: Icon(
                  _verRepetir
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
              ),
            ),
            validator: (v) => v != _nuevaCtrl.text
                ? 'Las contraseñas no coinciden'
                : null,
          ),

          if (_error != null) ...[
            const SizedBox(height: espacio12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 16, color: colorError),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _error!,
                    style: const TextStyle(
                        color: colorError, fontSize: tamano14),
                  ),
                ),
              ],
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

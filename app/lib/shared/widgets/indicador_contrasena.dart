// Widget de indicador de fortaleza y requisitos de contraseña.
// Capa: shared/widgets; usado por CambiarContrasenaPantalla y cualquier
// formulario que pida una contraseña nueva.

import 'package:flutter/material.dart';
import '../../core/tema/tokens.dart';

/// Requisito individual de la contraseña.
class _Requisito {
  const _Requisito({required this.etiqueta, required this.cumple});

  final String etiqueta;
  final bool Function(String) cumple;
}

/// Requisitos que debe cumplir la contraseña.
const List<_Requisito> _requisitos = [
  _Requisito(
    etiqueta: 'Mínimo 12 caracteres',
    cumple: _tieneLongitud,
  ),
  _Requisito(
    etiqueta: 'Al menos una mayúscula (A-Z)',
    cumple: _tieneMayuscula,
  ),
  _Requisito(
    etiqueta: 'Al menos una minúscula (a-z)',
    cumple: _tieneMinuscula,
  ),
  _Requisito(
    etiqueta: 'Al menos un número (0-9)',
    cumple: _tieneNumero,
  ),
  _Requisito(
    etiqueta: 'Al menos un carácter especial (!@#\$%…)',
    cumple: _tieneEspecial,
  ),
];

bool _tieneLongitud(String c) => c.length >= 12;
bool _tieneMayuscula(String c) => RegExp(r'[A-Z]').hasMatch(c);
bool _tieneMinuscula(String c) => RegExp(r'[a-z]').hasMatch(c);
bool _tieneNumero(String c) => RegExp(r'[0-9]').hasMatch(c);
bool _tieneEspecial(String c) => RegExp(r'[^A-Za-z0-9]').hasMatch(c);

/// Calcula cuántos requisitos cumple la contraseña (0-5).
int calcularFuerza(String contrasena) =>
    _requisitos.where((r) => r.cumple(contrasena)).length;

/// Devuelve true si todos los requisitos se cumplen.
bool contrasenaEsValida(String contrasena) =>
    calcularFuerza(contrasena) == _requisitos.length;

/// Muestra la barra de fuerza y la lista de requisitos.
/// Se muestra solo cuando [contrasena] no está vacía.
class IndicadorContrasena extends StatelessWidget {
  /// Contraseña que se evalúa en tiempo real.
  final String contrasena;

  /// Crea el indicador. Usado por formularios de cambio de contraseña.
  const IndicadorContrasena({super.key, required this.contrasena});

  static const _coloresBarra = [
    Color(0xFFE5E7EB), // 0 — sin escribir
    Color(0xFFDC2626), // 1 — muy débil
    Color(0xFFFB923C), // 2 — débil
    Color(0xFFFACC15), // 3 — regular
    Color(0xFF60A5FA), // 4 — buena
    Color(0xFF22C55E), // 5 — fuerte
  ];

  static const _etiquetasFuerza = ['', 'Muy débil', 'Débil', 'Regular', 'Buena', 'Fuerte'];

  static const _coloresEtiqueta = [
    colorTextoSecundario,
    colorError,
    Color(0xFFF97316),
    Color(0xFFCA8A04),
    Color(0xFF2563EB),
    Color(0xFF16A34A),
  ];

  @override
  Widget build(BuildContext context) {
    if (contrasena.isEmpty) return const SizedBox.shrink();

    final fuerza = calcularFuerza(contrasena).clamp(0, 5);
    final colorBarra = _coloresBarra[fuerza];
    final etiqueta = _etiquetasFuerza[fuerza];
    final colorEtiqueta = _coloresEtiqueta[fuerza];
    final porcentaje = fuerza / _requisitos.length;

    return Semantics(
      label: 'Indicador de fortaleza de contraseña: $etiqueta',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: espacio8),

          // Barra de progreso
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: porcentaje),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    builder: (_, valor, __) => LinearProgressIndicator(
                      value: valor,
                      minHeight: 6,
                      backgroundColor: colorBorde,
                      valueColor: AlwaysStoppedAnimation(colorBarra),
                    ),
                  ),
                ),
              ),
              if (etiqueta.isNotEmpty) ...[
                const SizedBox(width: espacio8),
                Text(
                  etiqueta,
                  style: TextStyle(
                    fontSize: tamano12,
                    fontWeight: FontWeight.w500,
                    color: colorEtiqueta,
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: espacio8),

          // Lista de requisitos
          ...List.generate(_requisitos.length, (i) {
            final req = _requisitos[i];
            final cumple = req.cumple(contrasena);
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: Icon(
                      cumple ? Icons.check_rounded : Icons.close_rounded,
                      key: ValueKey(cumple),
                      size: 14,
                      color: cumple ? const Color(0xFF22C55E) : colorTextoSecundario,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    req.etiqueta,
                    style: TextStyle(
                      fontSize: tamano12,
                      color: cumple ? const Color(0xFF16A34A) : colorTextoSecundario,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

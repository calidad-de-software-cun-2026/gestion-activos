// Encabezado de las pantallas de inicio del celular. Capa: shared/widgets.
import 'package:flutter/material.dart';
import '../../core/tema/tokens.dart';

/// "Ana María Pérez" -> "AP". Usada por el avatar.
String iniciales(String nombre) {
  final partes = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (partes.isEmpty) return '?';
  final primera = partes.first[0];
  final ultima = partes.length > 1 ? partes.last[0] : '';
  return (primera + ultima).toUpperCase();
}

/// AppBar con avatar, saludo y rol. [bottom] suele ser un MenuPestanas.
AppBar barraDeInicio({
  required String nombre,
  required String rol,
  required VoidCallback alSalir,
  PreferredSizeWidget? bottom,
}) {
  final primerNombre = nombre.trim().split(RegExp(r'\s+')).first;
  return AppBar(
    toolbarHeight: 72,
    titleSpacing: espacio16,
    title: Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: colorPrimarioSuave,
          child: Text(
            iniciales(nombre),
            style: const TextStyle(
              color: colorPrimario,
              fontWeight: FontWeight.w600,
              fontSize: tamano14,
            ),
          ),
        ),
        const SizedBox(width: espacio12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Hola, $primerNombre',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                rol,
                style: const TextStyle(
                  fontSize: tamano12,
                  fontWeight: FontWeight.w500,
                  color: colorTextoSecundario,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
    actions: [
      IconButton(
        tooltip: 'Cerrar sesión',
        onPressed: alSalir,
        icon: const Icon(Icons.logout_rounded),
      ),
      const SizedBox(width: espacio4),
    ],
    bottom: bottom,
  );
}

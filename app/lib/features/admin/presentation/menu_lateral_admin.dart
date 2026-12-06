// Piezas del menú lateral del admin en escritorio. Capa: features/admin/presentation (RF-01).
import 'package:flutter/material.dart';
import '../../../core/tema/tokens.dart';

/// Logo y nombre de la app arriba del menú.
class MarcaApp extends StatelessWidget {
  const MarcaApp({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      espacio16,
      espacio24,
      espacio16,
      espacio16,
    ),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [colorPrimario, colorPrimarioHover],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.inventory_2_outlined,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: espacio12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Gestión de Activos',
                style: TextStyle(
                  fontSize: tamano14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                'Help desk',
                style: TextStyle(
                  fontSize: tamano12,
                  color: colorTextoSecundario,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Opción del menú lateral: el fondo y el color cambian con una transición corta.
class ItemMenuLateral extends StatefulWidget {
  final IconData icono;
  final String etiqueta;
  final bool activo;
  final VoidCallback onTap;
  final int contador;
  const ItemMenuLateral({
    super.key,
    required this.icono,
    required this.etiqueta,
    required this.activo,
    required this.onTap,
    this.contador = 0,
  });

  @override
  State<ItemMenuLateral> createState() => _ItemMenuLateralState();
}

class _ItemMenuLateralState extends State<ItemMenuLateral> {
  bool _encima = false;

  @override
  Widget build(BuildContext context) {
    final activo = widget.activo;
    final color = activo ? colorPrimario : colorTextoSecundario;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: espacio12, vertical: 2),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _encima = true),
        onExit: (_) => setState(() => _encima = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: transicion,
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(
              horizontal: espacio12,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: activo
                  ? colorPrimarioSuave
                  : (_encima ? colorHoverFila : Colors.transparent),
              borderRadius: BorderRadius.circular(radioControl),
            ),
            child: Row(
              children: [
                Icon(widget.icono, size: 18, color: color),
                const SizedBox(width: espacio12),
                Expanded(
                  child: AnimatedDefaultTextStyle(
                    duration: transicion,
                    style: TextStyle(
                      fontFamily: fuenteBase,
                      fontSize: tamano14,
                      color: activo ? colorPrimario : colorTexto,
                      fontWeight: activo ? FontWeight.w600 : FontWeight.w500,
                    ),
                    child: Text(widget.etiqueta),
                  ),
                ),
                if (widget.contador > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: espacio8,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: colorPrimario,
                      borderRadius: BorderRadius.circular(radioPildora),
                    ),
                    child: Text(
                      '${widget.contador}',
                      semanticsLabel: '${widget.contador} tickets sin asignar',
                      style: const TextStyle(
                        fontSize: tamano12,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

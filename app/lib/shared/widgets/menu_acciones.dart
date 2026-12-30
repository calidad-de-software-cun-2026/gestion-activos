// Menú ⋮ con las acciones de una fila o tarjeta. Capa: shared/widgets.
// Equivalente a web/src/shared/ui/menuAcciones.tsx: mismas opciones, orden y colores.
import 'package:flutter/material.dart';
import '../../core/tema/tokens.dart';

/// Una opción del menú. [peligro] la pinta en rojo y la separa de las demás.
class AccionMenu {
  final String etiqueta;
  final IconData icono;
  final bool peligro;
  final VoidCallback alElegir;
  const AccionMenu({
    required this.etiqueta,
    required this.icono,
    required this.alElegir,
    this.peligro = false,
  });
}

/// Botón ⋮ que abre las acciones. Usado por las tablas y tarjetas de los 3 roles.
/// [nombre] identifica la fila para lectores de pantalla ("Acciones de EQ-0001").
class MenuAcciones extends StatelessWidget {
  final String nombre;
  final List<AccionMenu> acciones;
  const MenuAcciones({super.key, required this.nombre, required this.acciones});

  @override
  Widget build(BuildContext context) {
    if (acciones.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<AccionMenu>(
      tooltip: 'Acciones de $nombre',
      icon: const Icon(Icons.more_vert, color: colorTextoSecundario),
      position: PopupMenuPosition.under,
      color: colorSuperficie,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: colorBorde),
        borderRadius: BorderRadius.circular(radioTarjeta),
      ),
      onSelected: (a) => a.alElegir(),
      itemBuilder: (_) => [
        for (final (i, a) in acciones.indexed) ...[
          if (a.peligro && i > 0) const PopupMenuDivider(),
          PopupMenuItem(
            value: a,
            child: _Opcion(accion: a),
          ),
        ],
      ],
    );
  }
}

class _Opcion extends StatelessWidget {
  final AccionMenu accion;
  const _Opcion({required this.accion});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        accion.icono,
        size: 20,
        color: accion.peligro ? colorError : colorTextoSecundario,
      ),
      const SizedBox(width: espacio12),
      Flexible(
        child: Text(
          accion.etiqueta,
          style: TextStyle(
            fontSize: tamano14,
            color: accion.peligro ? colorError : colorTexto,
          ),
        ),
      ),
    ],
  );
}

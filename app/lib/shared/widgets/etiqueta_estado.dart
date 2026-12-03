// Etiqueta de estado de equipo. Capa: shared/widgets (RF-03).
import 'package:flutter/material.dart';
import '../../core/tema/tokens.dart';

class ConfigEstadoEquipo {
  final String etiqueta;
  final Color fondo;
  final Color texto;
  final Color punto;
  const ConfigEstadoEquipo(this.etiqueta, this.fondo, this.texto, this.punto);
}

ConfigEstadoEquipo configEstadoEquipo(String estado) {
  switch (estado) {
    case 'disponible':
      return const ConfigEstadoEquipo(
        'Disponible',
        equipoDisponibleFondo,
        equipoDisponibleTexto,
        equipoDisponiblePunto,
      );
    case 'asignado':
      return const ConfigEstadoEquipo(
        'Asignado',
        equipoAsignadoFondo,
        equipoAsignadoTexto,
        equipoAsignadoPunto,
      );
    case 'en_mantenimiento':
      return const ConfigEstadoEquipo(
        'En mantenimiento',
        equipoMantenimientoFondo,
        equipoMantenimientoTexto,
        equipoMantenimientoPunto,
      );
    case 'dado_de_baja':
      return const ConfigEstadoEquipo(
        'Dado de baja',
        equipoBajaFondo,
        equipoBajaTexto,
        equipoBajaPunto,
      );
    default:
      return ConfigEstadoEquipo(
        estado,
        colorHoverFila,
        colorTexto,
        colorTextoSecundario,
      );
  }
}

/// Píldora de estado de equipo. Usada por listados de equipos.
class EtiquetaEstado extends StatelessWidget {
  final String estado;
  const EtiquetaEstado({super.key, required this.estado});
  @override
  Widget build(BuildContext context) {
    final c = configEstadoEquipo(estado);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: espacio12,
        vertical: espacio4,
      ),
      decoration: BoxDecoration(
        color: c.fondo,
        borderRadius: BorderRadius.circular(radioPildora),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: c.punto, shape: BoxShape.circle),
          ),
          const SizedBox(width: espacio8),
          Text(
            c.etiqueta,
            style: TextStyle(
              color: c.texto,
              fontSize: tamano12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

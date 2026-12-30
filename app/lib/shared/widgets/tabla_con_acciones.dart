// Tabla de escritorio con la columna de acciones siempre a la vista. Capa: shared/widgets.
import 'package:flutter/material.dart';
import '../../core/tema/tokens.dart';

/// Una fila: sus celdas, su menú ⋮ y, si aplica, qué pasa al tocarla.
class FilaConAcciones {
  final List<DataCell> celdas;
  final Widget menu;
  final VoidCallback? alTocar;
  const FilaConAcciones({
    required this.celdas,
    required this.menu,
    this.alTocar,
  });
}

/// Si los datos no caben, se desplazan de lado y las acciones quedan fijas a la
/// derecha. Usada por usuarios, equipos y tickets del admin.
class TablaConAcciones extends StatefulWidget {
  final List<String> columnas;
  final List<FilaConAcciones> filas;
  const TablaConAcciones({
    super.key,
    required this.columnas,
    required this.filas,
  });

  @override
  State<TablaConAcciones> createState() => _TablaConAccionesState();
}

class _TablaConAccionesState extends State<TablaConAcciones> {
  final _lateral = ScrollController();

  // Ambas tablas usan los mismos altos para que las filas queden alineadas.
  static const _altoEncabezado = 48.0;
  static const _altoFila = 52.0;
  static const _estiloEncabezado = TextStyle(
    fontFamily: fuenteBase,
    fontSize: tamano12,
    color: colorTextoSecundario,
    fontWeight: FontWeight.w500,
  );
  static const _estiloDatos = TextStyle(
    fontFamily: fuenteBase,
    fontSize: tamano14,
    color: colorTexto,
  );

  @override
  void dispose() {
    _lateral.dispose();
    super.dispose();
  }

  DataTable _tabla({
    required List<DataColumn> columnas,
    required List<DataRow> filas,
    required double margen,
    double separacion = 0,
  }) => DataTable(
    showCheckboxColumn: false,
    headingRowHeight: _altoEncabezado,
    dataRowMinHeight: _altoFila,
    dataRowMaxHeight: _altoFila,
    horizontalMargin: margen,
    columnSpacing: separacion,
    headingTextStyle: _estiloEncabezado,
    dataTextStyle: _estiloDatos,
    columns: columnas,
    rows: filas,
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colorSuperficie,
        border: Border.all(color: colorBorde),
        borderRadius: BorderRadius.circular(radioTarjeta),
      ),
      child: SingleChildScrollView(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, medidas) => Scrollbar(
                  controller: _lateral,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _lateral,
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minWidth: medidas.maxWidth),
                      child: _tabla(
                        // En ventanas pequeñas se juntan para que quepa más.
                        margen: medidas.maxWidth < 800 ? espacio16 : espacio24,
                        separacion: medidas.maxWidth < 800
                            ? espacio16
                            : espacio32,
                        columnas: [
                          for (final c in widget.columnas)
                            DataColumn(label: Text(c)),
                        ],
                        filas: [
                          for (final f in widget.filas)
                            DataRow(
                              onSelectChanged: f.alTocar == null
                                  ? null
                                  : (_) => f.alTocar!(),
                              cells: f.celdas,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(left: BorderSide(color: colorBorde)),
              ),
              child: _tabla(
                margen: espacio16,
                columnas: const [DataColumn(label: Text('ACCIONES'))],
                filas: [
                  for (final f in widget.filas)
                    DataRow(cells: [DataCell(Center(child: f.menu))]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

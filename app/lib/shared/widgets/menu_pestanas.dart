// Menú de pestañas del celular con deslizamiento lateral. Capa: shared/widgets.
// Las pestañas se desplazan de lado si no caben (así el texto nunca se monta) y la
// píldora de la elegida se desliza siguiendo el dedo al pasar de una pestaña a otra.
import 'package:flutter/material.dart';
import '../../core/tema/tokens.dart';

typedef Pestana = ({IconData icono, String texto});

/// Va en `AppBar.bottom`. Necesita un DefaultTabController (o [controller]).
class MenuPestanas extends StatelessWidget implements PreferredSizeWidget {
  final List<Pestana> pestanas;
  final TabController? controller;
  const MenuPestanas({super.key, required this.pestanas, this.controller});

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: colorSuperficie,
        border: Border(bottom: BorderSide(color: colorBorde)),
      ),
      child: TabBar(
        controller: controller,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          espacio12,
          espacio4,
          espacio12,
          espacio12,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: espacio16),
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: colorPrimarioSuave,
          borderRadius: BorderRadius.circular(radioPildora),
          border: Border.all(color: colorPrimario.withValues(alpha: 0.18)),
        ),
        dividerColor: Colors.transparent,
        labelColor: colorPrimario,
        unselectedLabelColor: colorTextoSecundario,
        labelStyle: const TextStyle(
          fontFamily: fuenteBase,
          fontSize: tamano14,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: fuenteBase,
          fontSize: tamano14,
          fontWeight: FontWeight.w500,
        ),
        splashBorderRadius: BorderRadius.circular(radioPildora),
        overlayColor: WidgetStatePropertyAll(
          colorPrimario.withValues(alpha: 0.06),
        ),
        tabs: [
          for (final p in pestanas)
            Tab(
              height: 40,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(p.icono, size: 18),
                  const SizedBox(width: espacio8),
                  Text(p.texto, maxLines: 1, softWrap: false),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

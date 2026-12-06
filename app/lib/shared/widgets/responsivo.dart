// Ayudas para pantallas angostas (celular). Capa: shared/widgets.
import 'package:flutter/widgets.dart';

/// Ancho desde el que se usa el diseño de escritorio (menú lateral y tablas).
const anchoEscritorio = 720.0;

/// true en un celular o una ventana angosta. Usado por las pantallas del admin.
bool esAngosto(BuildContext context) =>
    MediaQuery.sizeOf(context).width < anchoEscritorio;

/// Margen de las pantallas: más pequeño en el celular.
EdgeInsets margenPantalla(BuildContext context) =>
    EdgeInsets.all(esAngosto(context) ? 16 : 24);

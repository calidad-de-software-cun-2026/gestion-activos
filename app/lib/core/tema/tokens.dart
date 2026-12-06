// Tokens de diseño de la app.
// Capa: core/tema; fuente única usada por ThemeData y pantallas.

import 'package:flutter/material.dart';

/// Color primario. Usado en botones y acentos.
const Color colorPrimario = Color(0xFF2563EB);

/// Color primario hover. Usado en estados hover/pressed.
const Color colorPrimarioHover = Color(0xFF1D4ED8);

/// Tinte suave del primario. Usado en el menú activo y la pestaña elegida.
const Color colorPrimarioSuave = Color(0xFFEFF6FF);

/// Fondo de página. Usado en scaffolds.
const Color colorFondoPagina = Color(0xFFF9FAFB);

/// Superficie. Usado en tarjetas y contenedores.
const Color colorSuperficie = Color(0xFFFFFFFF);

/// Borde. Usado en tarjetas e inputs.
const Color colorBorde = Color(0xFFE5E7EB);

/// Hover de fila. Usado en estados interactivos suaves.
const Color colorHoverFila = Color(0xFFF3F4F6);

/// Texto principal. Usado en tipografía base.
const Color colorTexto = Color(0xFF111827);

/// Texto secundario. Usado en subtítulos y apoyo.
const Color colorTextoSecundario = Color(0xFF6B7280);

/// Error. Usado en validaciones y mensajes de error.
const Color colorError = Color(0xFFDC2626);

/// Radio de control. Usado en inputs y botones.
const double radioControl = 8;

/// Radio de tarjeta. Usado en cards.
const double radioTarjeta = 12;

/// Radio de píldora. Usado en etiquetas.
const double radioPildora = 9999;

/// Espacios del sistema. Usados en layout.
const double espacio4 = 4;
const double espacio8 = 8;
const double espacio12 = 12;
const double espacio16 = 16;
const double espacio24 = 24;
const double espacio32 = 32;
const double espacio48 = 48;

/// Fuente base. Usada en ThemeData.
const String fuenteBase = 'Inter';

/// Tamaños tipográficos. Usados en ThemeData y pantallas.
const double tamano12 = 12;
const double tamano14 = 14;
const double tamano16 = 16;
const double tamano20 = 20;
const double tamano24 = 24;
const double tamano30 = 30;

/// Sombra flotante. Usada solo en modales/menús.
const List<BoxShadow> sombraFlotante = [
  BoxShadow(
    color: Color.fromRGBO(17, 24, 39, 0.08),
    blurRadius: 24,
    offset: Offset(0, 8),
  ),
];

/// Sombra muy suave. Usada en tarjetas y en la barra de pestañas.
const List<BoxShadow> sombraSuave = [
  BoxShadow(
    color: Color.fromRGBO(17, 24, 39, 0.04),
    blurRadius: 8,
    offset: Offset(0, 2),
  ),
];

/// Duración de transición. Usada en animaciones cortas.
const Duration transicion = Duration(milliseconds: 180);

/// Duración del deslizamiento del menú de pestañas.
const Duration transicionMenu = Duration(milliseconds: 280);

// Tintes estado equipo (RF-03). Fuente: docs/diseno/tokens.md.
const Color equipoDisponibleFondo = Color(0xFFF0FDF4);
const Color equipoDisponibleTexto = Color(0xFF15803D);
const Color equipoDisponiblePunto = Color(0xFF16A34A);
const Color equipoAsignadoFondo = Color(0xFFEFF6FF);
const Color equipoAsignadoTexto = Color(0xFF1D4ED8);
const Color equipoAsignadoPunto = Color(0xFF2563EB);
const Color equipoMantenimientoFondo = Color(0xFFFFFBEB);
const Color equipoMantenimientoTexto = Color(0xFFB45309);
const Color equipoMantenimientoPunto = Color(0xFFF59E0B);
const Color equipoBajaFondo = Color(0xFFF3F4F6);
const Color equipoBajaTexto = Color(0xFF374151);
const Color equipoBajaPunto = Color(0xFF6B7280);

// ---------- Tickets (mismos valores que web/src/shared/estilos/tokens.css) ----------
const Color ticketAbiertoFondo = Color(0xFFF3F4F6);
const Color ticketAbiertoTexto = Color(0xFF374151);
const Color ticketAbiertoPunto = Color(0xFF6B7280);
const Color ticketAsignadoFondo = Color(0xFFEFF6FF);
const Color ticketAsignadoTexto = Color(0xFF1D4ED8);
const Color ticketAsignadoPunto = Color(0xFF2563EB);
const Color ticketEnProcesoFondo = Color(0xFFFFFBEB);
const Color ticketEnProcesoTexto = Color(0xFFB45309);
const Color ticketEnProcesoPunto = Color(0xFFF59E0B);
const Color ticketResueltoFondo = Color(0xFFF0FDF4);
const Color ticketResueltoTexto = Color(0xFF15803D);
const Color ticketResueltoPunto = Color(0xFF16A34A);
const Color ticketCerradoFondo = Color(0xFFE5E7EB);
const Color ticketCerradoTexto = Color(0xFF1F2937);
const Color ticketCerradoPunto = Color(0xFF4B5563);
const Color prioridadBaja = Color(0xFF9CA3AF);
const Color prioridadMedia = Color(0xFFF59E0B);
const Color prioridadAlta = Color(0xFFDC2626);

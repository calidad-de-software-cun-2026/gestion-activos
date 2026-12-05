// Validador de código QR de equipo. Capa: features/tickets/domain (RF-05).
String? codigoDesdeQr(String leido) {
  final limpio = leido.trim();
  final reg = RegExp(r'^EQ-\d{4,}$');
  if (!reg.hasMatch(limpio)) return null;
  return limpio;
}

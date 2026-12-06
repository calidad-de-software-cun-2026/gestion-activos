// Detección de plataforma. Capa: core (RF-01).
import 'dart:io';
import 'package:flutter/foundation.dart';

/// true en Windows, Linux y macOS: no hay escáner de QR ni cámara para fotos.
bool esPlataformaEscritorio() {
  if (kIsWeb) return false;
  return Platform.isWindows || Platform.isLinux || Platform.isMacOS;
}

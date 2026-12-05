// Traduce excepciones a un aviso legible en español.
// Capa: core; usada por todas las pantallas al mostrar errores.
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../api/cliente_api.dart';

/// Devuelve el texto que ve el usuario para cualquier error.
/// Las reglas de la BD (P0001) y el backend (`detail`) ya llegan en español.
String mensajeDeError(Object error) {
  if (error is ErrorApi) return error.mensaje;
  if (error is PostgrestException) {
    if (error.code == '42501') return 'No tienes permiso para esta acción.';
    if (error.code == '23505') return 'Ya existe un registro con ese dato.';
    if (error.code == 'P0001') return error.message;
    return 'No se pudo completar la operación. Intenta de nuevo.';
  }
  if (error is SocketException ||
      error is http.ClientException ||
      error is AuthRetryableFetchException ||
      error is HandshakeException) {
    return 'Sin conexión con el servidor. Revisa tu red.';
  }
  return 'Ocurrió un error inesperado. Intenta de nuevo.';
}

// Pruebas del traductor de errores. Capa: tests (avisos en español).
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_activos/core/api/cliente_api.dart';
import 'package:gestion_activos/core/errores/mensaje_error.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('regla de la BD (P0001) muestra su mensaje', () {
    const e = PostgrestException(
      message: 'Solo se puede asignar un equipo a un empleado activo',
      code: 'P0001',
    );
    expect(
      mensajeDeError(e),
      'Solo se puede asignar un equipo a un empleado activo',
    );
  });

  test('RLS (42501) no muestra el texto técnico', () {
    const e = PostgrestException(
      message: 'new row violates row-level security',
      code: '42501',
    );
    expect(mensajeDeError(e), 'No tienes permiso para esta acción.');
  });

  test('ErrorApi muestra el detail del backend', () {
    expect(
      mensajeDeError(ErrorApi('El correo ya existe', estado: 409)),
      'El correo ya existe',
    );
  });

  test('error desconocido no expone detalles internos', () {
    expect(
      mensajeDeError(StateError('x')),
      'Ocurrió un error inesperado. Intenta de nuevo.',
    );
  });
}

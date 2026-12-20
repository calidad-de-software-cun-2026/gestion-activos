// Repositorio de autenticación con Supabase.
// Capa: features/auth/data; usado por providers y pantallas.

import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/perfil.dart';

/// Encapsula operaciones de autenticación. Usado por capa de presentación (RF-01).
class AuthRepositorio {
  /// Cliente Supabase inyectable para pruebas.
  final SupabaseClient cliente;

  /// Crea el repositorio. Usado por provider y tests.
  AuthRepositorio(this.cliente);

  /// Expone cambios de sesión. Usado por sesionProvider.
  Stream<AuthState> cambiosSesion() => cliente.auth.onAuthStateChange;

  /// Obtiene sesión actual. Usado por bootstrap de sesión.
  Session? sesionActual() => cliente.auth.currentSession;

  /// Inicia sesión por correo/contraseña. Usado por LoginPantalla (RF-01).
  Future<void> iniciarSesion({
    required String correo,
    required String contrasena,
  }) async {
    await cliente.auth.signInWithPassword(email: correo, password: contrasena);
  }

  /// Cierra sesión actual. Usado por menús y pantallas de acceso (RF-01).
  Future<void> cerrarSesion() async {
    await cliente.auth.signOut();
  }

  /// Carga perfil propio; null si no existe/activo no visible. Usado por sesión (RF-01).
  Future<Perfil?> obtenerPerfilActual() async {
    final usuario = cliente.auth.currentUser;
    if (usuario == null) return null;

    final data = await cliente
        .from('perfiles')
        .select('id, nombre, rol, activo, debe_cambiar_contrasena')
        .eq('id', usuario.id)
        .maybeSingle();

    if (data == null) return null;
    return Perfil.desdeMapa(Map<String, dynamic>.from(data));
  }

  /// Cambia la contraseña del usuario con sesión. Usado al primer ingreso.
  Future<void> cambiarContrasena(String nueva) async {
    await cliente.auth.updateUser(UserAttributes(password: nueva));
  }

  /// Quita la marca de cambio de contraseña pendiente. Usado tras cambiarla.
  Future<void> marcarContrasenaCambiada(String usuarioId) async {
    await cliente
        .from('perfiles')
        .update({'debe_cambiar_contrasena': false})
        .eq('id', usuarioId);
  }
}

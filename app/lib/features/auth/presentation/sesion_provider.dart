// Providers de sesión y autenticación.
// Capa: features/auth/presentation; usados por router y pantallas.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repositorio.dart';
import '../domain/perfil.dart';

/// Estado de sesión consumido por UI/router. Usado en toda la app (RF-01).
class EstadoSesion {
  /// Indica si se está cargando sesión/perfil.
  final bool cargando;

  /// Sesión activa de Supabase.
  final Session? sesion;

  /// Perfil del usuario autenticado.
  final Perfil? perfil;

  /// Mensaje para casos como cuenta desactivada.
  final String? mensaje;

  /// Crea estado de sesión. Usado por SesionController.
  const EstadoSesion({
    required this.cargando,
    this.sesion,
    this.perfil,
    this.mensaje,
  });

  /// Estado inicial. Usado al arrancar app.
  factory EstadoSesion.inicial() => const EstadoSesion(cargando: true);
}

/// Provider del repositorio de auth. Usado por SesionController.
final authRepositorioProvider = Provider<AuthRepositorio>((ref) {
  return AuthRepositorio(Supabase.instance.client);
});

/// Notificador de sesión para refreshListenable de GoRouter. Usado por router.
final sesionCambioProvider = ChangeNotifierProvider<ValueNotifier<int>>((ref) {
  return ValueNotifier<int>(0);
});

/// Controller de sesión. Usado por pantallas para leer estado actual.
final sesionControllerProvider =
    NotifierProvider<SesionController, EstadoSesion>(SesionController.new);

/// Controla carga de sesión/perfil y caso de perfil vacío. Usado por router/UI (RF-01).
class SesionController extends Notifier<EstadoSesion> {
  StreamSubscription<AuthState>? _sub;

  @override
  EstadoSesion build() {
    ref.onDispose(() {
      _sub?.cancel();
    });
    _iniciar();
    return EstadoSesion.inicial();
  }

  void _iniciar() {
    final repositorio = ref.read(authRepositorioProvider);
    _cargar(repositorio.sesionActual());
    _sub = repositorio.cambiosSesion().listen((evento) {
      _cargar(evento.session);
    });
  }

  Future<void> _cargar(Session? sesion) async {
    state = EstadoSesion(
      cargando: true,
      sesion: sesion,
      perfil: null,
      mensaje: null,
    );
    ref.read(sesionCambioProvider).value++;

    if (sesion == null) {
      state = const EstadoSesion(cargando: false);
      ref.read(sesionCambioProvider).value++;
      return;
    }

    try {
      final repositorio = ref.read(authRepositorioProvider);
      final perfil = await repositorio.obtenerPerfilActual();
      if (perfil == null) {
        // Regla RF-01: sesión con perfil vacío/inactivo debe cerrar sesión y avisar.
        await repositorio.cerrarSesion();
        state = const EstadoSesion(
          cargando: false,
          mensaje: 'Tu cuenta está desactivada. Contacta al administrador.',
        );
      } else {
        state = EstadoSesion(cargando: false, sesion: sesion, perfil: perfil);
      }
    } catch (_) {
      state = const EstadoSesion(
        cargando: false,
        mensaje: 'No se pudo cargar el perfil.',
      );
    }
    ref.read(sesionCambioProvider).value++;
  }

  /// Cierra sesión manualmente. Usado por botones de cerrar sesión.
  Future<void> cerrarSesion() =>
      ref.read(authRepositorioProvider).cerrarSesion();

  /// Inicia sesión. Usado por LoginPantalla.
  Future<void> iniciarSesion(String correo, String contrasena) {
    return ref
        .read(authRepositorioProvider)
        .iniciarSesion(correo: correo, contrasena: contrasena);
  }
}

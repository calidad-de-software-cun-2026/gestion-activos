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
///
/// Solo vuelve a pedir el perfil cuando cambia el usuario. Los eventos del mismo
/// usuario (renovación del token cada hora) solo actualizan la sesión, para no
/// sacar al usuario de la pantalla en la que está.
class SesionController extends Notifier<EstadoSesion> {
  static const _mensajeDesactivada =
      'Tu cuenta está desactivada. Contacta al administrador.';
  static const _mensajeSinConexion =
      'No se pudo cargar el perfil. Revisa tu conexión.';

  StreamSubscription<AuthState>? _sub;

  /// Usuario cuyo perfil está cargado o cargándose.
  String? _usuarioCargado;

  /// Cada carga tiene un número; una respuesta vieja no pisa una más nueva.
  int _version = 0;

  /// Mensaje que debe sobrevivir al evento signedOut que dispara el propio cierre.
  String? _mensajePendiente;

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
    // Microtarea: state aún no existe mientras build() no termina.
    Future.microtask(() => _procesar(repositorio.sesionActual()));
    _sub = repositorio.cambiosSesion().listen((evento) {
      _procesar(evento.session);
    });
  }

  void _notificarRouter() => ref.read(sesionCambioProvider).value++;

  Future<void> _procesar(Session? sesion) async {
    final usuarioId = sesion?.user.id;

    // Sin sesión: limpiar, conservando el aviso si el cierre fue por cuenta desactivada.
    if (usuarioId == null) {
      _usuarioCargado = null;
      _version++;
      state = EstadoSesion(cargando: false, mensaje: _mensajePendiente);
      _mensajePendiente = null;
      _notificarRouter();
      return;
    }

    // Mismo usuario: token renovado u otro evento; no recargar el perfil.
    if (usuarioId == _usuarioCargado) {
      if (!state.cargando) {
        state = EstadoSesion(
          cargando: false,
          sesion: sesion,
          perfil: state.perfil,
          mensaje: state.mensaje,
        );
      }
      return;
    }

    _usuarioCargado = usuarioId;
    final version = ++_version;
    state = EstadoSesion(cargando: true, sesion: sesion);
    _notificarRouter();

    final repositorio = ref.read(authRepositorioProvider);
    try {
      final perfil = await repositorio.obtenerPerfilActual();
      if (version != _version) return;

      if (perfil == null) {
        // Regla RF-01: sesión con perfil vacío/inactivo cierra sesión y avisa, sin bucles.
        _mensajePendiente = _mensajeDesactivada;
        _usuarioCargado = null;
        state = const EstadoSesion(
          cargando: false,
          mensaje: _mensajeDesactivada,
        );
        _notificarRouter();
        await repositorio.cerrarSesion();
        return;
      }

      state = EstadoSesion(cargando: false, sesion: sesion, perfil: perfil);
    } catch (error) {
      if (version != _version) return;
      // Solo se cierra la sesión con un error de autorización. Un fallo de red
      // es transitorio: se muestra el aviso y se permite reintentar.
      if (!_esErrorDeAutenticacion(error)) {
        state = EstadoSesion(
          cargando: false,
          sesion: sesion,
          mensaje: _mensajeSinConexion,
        );
        _notificarRouter();
        return;
      }
      _usuarioCargado = null;
      _mensajePendiente = _mensajeSinConexion;
      state = EstadoSesion(cargando: false, mensaje: _mensajePendiente);
      await repositorio.cerrarSesion();
    }
    _notificarRouter();
  }

  /// Un error es de autorización cuando Supabase responde 401/403.
  /// Los demás (red, servidor) son fallos transitorios.
  bool _esErrorDeAutenticacion(Object error) {
    if (error is AuthException) {
      return error.statusCode == '401' || error.statusCode == '403';
    }
    return false;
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

  /// Cambia la contraseña obligatoria y actualiza el perfil en pantalla.
  /// Usado por CambiarContrasenaPantalla.
  Future<void> cambiarContrasenaObligatoria(String nueva) async {
    final perfil = state.perfil;
    if (perfil == null) {
      throw StateError('No hay una sesión activa');
    }
    final repositorio = ref.read(authRepositorioProvider);
    await repositorio.cambiarContrasena(nueva);
    await repositorio.marcarContrasenaCambiada(perfil.id);
    final actualizado = await repositorio.obtenerPerfilActual();
    if (actualizado != null) {
      state = EstadoSesion(
        cargando: false,
        sesion: state.sesion,
        perfil: actualizado,
        mensaje: state.mensaje,
      );
      _notificarRouter();
    }
  }
}

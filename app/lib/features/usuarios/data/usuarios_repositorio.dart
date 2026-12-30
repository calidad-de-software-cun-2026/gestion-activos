// Repositorio usuarios via backend. Capa: features/usuarios/data (RF-02).
import '../../../core/api/cliente_api.dart';
import '../domain/usuario.dart';

class UsuariosRepositorio {
  final ClienteApi api;
  UsuariosRepositorio(this.api);

  Future<List<Usuario>> listar() => api.getJson(
    '/usuarios',
    (j) => (j as List)
        .map((e) => Usuario.desdeMapa(Map<String, dynamic>.from(e)))
        .toList(),
  );
  Future<Usuario> crear({
    required String nombre,
    required String correo,
    required String rol,
    required String contrasena,
  }) => api.postJson('/usuarios', {
    'nombre': nombre,
    'correo': correo,
    'rol': rol,
    'contrasena': contrasena,
  }, (j) => Usuario.desdeMapa(Map<String, dynamic>.from(j)));
  Future<Usuario> actualizar(String id, {String? nombre, String? rol}) =>
      api.patchJson('/usuarios/$id', {
        'nombre': ?nombre,
        'rol': ?rol,
      }, (j) => Usuario.desdeMapa(Map<String, dynamic>.from(j)));
  Future<void> desactivar(String id) =>
      api.postJson('/usuarios/$id/desactivar', {}, (_) {});
  Future<void> activar(String id) =>
      api.postJson('/usuarios/$id/activar', {}, (_) {});
  Future<String> restablecerContrasena(String usuarioId) =>
      api.postJson('/usuarios/$usuarioId/restablecer-contrasena', {}, (j) {
        final mapa = Map<String, dynamic>.from(j as Map);
        return mapa['contrasena_temporal'] as String;
      });
}

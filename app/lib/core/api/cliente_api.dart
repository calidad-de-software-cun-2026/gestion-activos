// Cliente HTTP autenticado al backend. Capa: core/api.
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/entorno.dart';

/// Error de API con mensaje legible desde `detail`.
class ErrorApi implements Exception {
  final String mensaje;
  final int estado;
  ErrorApi(this.mensaje, {this.estado = 500});
  @override
  String toString() => mensaje;
}

/// Cliente para endpoints backend. Usado por repositorios de features.
class ClienteApi {
  static const _tiempoEspera = Duration(seconds: 20);

  final SupabaseClient _supabase;
  final http.Client _http;
  ClienteApi(this._supabase, {http.Client? clienteHttp})
    : _http = clienteHttp ?? http.Client();

  Map<String, String> _headers(String? token) => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  Future<T> getJson<T>(String ruta, T Function(dynamic json) mapear) async {
    final token = _supabase.auth.currentSession?.accessToken;
    final resp = await _http
        .get(Uri.parse('$apiUrl$ruta'), headers: _headers(token))
        .timeout(_tiempoEspera);
    return _manejar(resp, mapear);
  }

  Future<T> postJson<T>(
    String ruta,
    Map<String, dynamic> cuerpo,
    T Function(dynamic json) mapear,
  ) async {
    final token = _supabase.auth.currentSession?.accessToken;
    final resp = await _http
        .post(
          Uri.parse('$apiUrl$ruta'),
          headers: _headers(token),
          body: jsonEncode(cuerpo),
        )
        .timeout(_tiempoEspera);
    return _manejar(resp, mapear);
  }

  Future<T> patchJson<T>(
    String ruta,
    Map<String, dynamic> cuerpo,
    T Function(dynamic json) mapear,
  ) async {
    final token = _supabase.auth.currentSession?.accessToken;
    final resp = await _http
        .patch(
          Uri.parse('$apiUrl$ruta'),
          headers: _headers(token),
          body: jsonEncode(cuerpo),
        )
        .timeout(_tiempoEspera);
    return _manejar(resp, mapear);
  }

  Future<List<int>> getBytes(String ruta) async {
    final token = _supabase.auth.currentSession?.accessToken;
    final resp = await _http
        .get(Uri.parse('$apiUrl$ruta'), headers: _headers(token))
        .timeout(_tiempoEspera);
    if (resp.statusCode >= 400) {
      throw _errorDesde(resp);
    }
    return resp.bodyBytes;
  }

  T _manejar<T>(http.Response resp, T Function(dynamic json) mapear) {
    if (resp.statusCode >= 400) {
      throw _errorDesde(resp);
    }
    if (resp.body.isEmpty) {
      return mapear(<String, dynamic>{});
    }
    final dynamic json;
    try {
      json = jsonDecode(resp.body);
    } catch (_) {
      throw ErrorApi(
        'Respuesta inválida del servidor',
        estado: resp.statusCode,
      );
    }
    return mapear(json);
  }

  ErrorApi _errorDesde(http.Response resp) {
    try {
      final json = jsonDecode(resp.body) as Map<String, dynamic>;
      final detail = json['detail'];
      if (detail is String && detail.isNotEmpty) {
        return ErrorApi(detail, estado: resp.statusCode);
      }
    } catch (_) {}
    return ErrorApi('Error API ${resp.statusCode}', estado: resp.statusCode);
  }

  /// Cierra el cliente HTTP interno. Usado al descartar el repositorio.
  void dispose() => _http.close();
}

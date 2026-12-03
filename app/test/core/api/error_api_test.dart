import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gestion_activos/core/api/cliente_api.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase extends Fake implements SupabaseClient {
  @override
  GoTrueClient get auth => _FakeAuth();
}

class _FakeAuth extends Fake implements GoTrueClient {
  @override
  Session? get currentSession => null;
}

void main() {
  test('ErrorApi lee detail de respuesta JSON', () async {
    final mock = MockClient(
      (req) async =>
          http.Response(jsonEncode({'detail': 'No autorizado'}), 403),
    );
    final api = ClienteApi(_FakeSupabase(), clienteHttp: mock);
    expect(
      () => api.getJson('/x', (j) => j),
      throwsA(
        predicate(
          (e) =>
              e is ErrorApi && e.mensaje == 'No autorizado' && e.estado == 403,
        ),
      ),
    );
  });
}

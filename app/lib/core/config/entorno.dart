// Configuración de entorno de la app. Capa: core/config.
import 'package:flutter/foundation.dart';

const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);

/// URL base del backend.
///
/// En desarrollo apunta a `localhost` para correr el backend local. En release
/// debe configurarse con `--dart-define=API_URL=https://...`.
const String apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:8000',
);

bool _esUrlSegura(String valor) {
  final uri = Uri.tryParse(valor);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Valida la configuración antes de arrancar la app.
///
/// En release exige HTTPS para [apiUrl], [supabaseUrl] y que exista la llave
/// publicable. Solo se permite HTTP en los hosts locales de desarrollo
/// (`localhost` y el emulador `10.0.2.2`). En debug no valida para no romper el
/// flujo local.
void validarEntorno() {
  if (!kReleaseMode) return;

  if (supabaseUrl.isEmpty || !_esUrlSegura(supabaseUrl)) {
    throw StateError('SUPABASE_URL debe ser una URL HTTPS: "$supabaseUrl"');
  }
  if (supabasePublishableKey.isEmpty) {
    throw StateError('Falta SUPABASE_PUBLISHABLE_KEY');
  }

  final uri = Uri.tryParse(apiUrl);
  final esLocal =
      uri != null && (uri.host == 'localhost' || uri.host == '10.0.2.2');
  if (uri == null || (uri.scheme != 'https' && !esLocal)) {
    throw StateError('API_URL debe usar HTTPS en release: $apiUrl');
  }
}

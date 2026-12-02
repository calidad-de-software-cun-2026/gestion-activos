// Configuración de entorno de la app.
// Capa: core/config; usada por inicialización de Supabase.

/// URL del proyecto Supabase. Usada en bootstrap de la app.
const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

/// Llave publicable de Supabase. Usada en bootstrap de la app.
const String supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);

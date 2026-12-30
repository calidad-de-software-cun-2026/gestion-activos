// Cliente Supabase del frontend web.
// Capa: core/infraestructura; usado por módulos de auth.

import { createClient } from '@supabase/supabase-js';

/**
 * Devuelve el valor de una variable de entorno obligatoria.
 * En producción falla claro; en desarrollo usa un relleno para poder arrancar.
 */
function requerida(nombre: string, valor: string | undefined, relleno: string): string {
  if (valor) return valor;
  if (import.meta.env.PROD) {
    throw new Error(
      `Falta la variable de entorno ${nombre}. Configúrala para que la web pueda conectarse a Supabase.`,
    );
  }
  return relleno;
}

const supabaseUrl = requerida(
  'VITE_SUPABASE_URL',
  import.meta.env.VITE_SUPABASE_URL,
  'https://placeholder.supabase.co',
);
const supabasePublishableKey = requerida(
  'VITE_SUPABASE_PUBLISHABLE_KEY',
  import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY,
  'publishable-placeholder',
);

/** Cliente Supabase web con llave publicable. Usado por auth y consultas cliente. */
export const supabase = createClient(supabaseUrl, supabasePublishableKey);

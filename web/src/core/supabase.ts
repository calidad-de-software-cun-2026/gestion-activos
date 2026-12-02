// Cliente Supabase del frontend web.
// Capa: core/infraestructura; usado por módulos de auth.

import { createClient } from '@supabase/supabase-js';

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL as string | undefined;
const supabasePublishableKey = import.meta.env
  .VITE_SUPABASE_PUBLISHABLE_KEY as string | undefined;

/** Cliente Supabase web con llave publicable. Usado por auth y consultas cliente. */
export const supabase = createClient(
  supabaseUrl || 'https://placeholder.supabase.co',
  supabasePublishableKey || 'publishable-placeholder',
);

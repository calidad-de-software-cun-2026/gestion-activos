// Cliente HTTP para el backend.
// Capa: core/infraestructura; usado por módulos que consumen API.

import { supabase } from './supabase';

const apiUrl = import.meta.env.VITE_API_URL ?? 'http://localhost:8000';

/** Realiza una petición autenticada al backend. Usada por módulos de datos. */
export async function llamarApi<T>(ruta: string, opciones: RequestInit = {}): Promise<T> {
  const {
    data: { session },
  } = await supabase.auth.getSession();

  const respuesta = await fetch(`${apiUrl}${ruta}`, {
    ...opciones,
    headers: {
      'Content-Type': 'application/json',
      ...(session?.access_token ? { Authorization: `Bearer ${session.access_token}` } : {}),
      ...(opciones.headers ?? {}),
    },
  });

  // El backend explica el error en 'detail' (ej: "No autorizado"); se muestra tal cual.
  if (!respuesta.ok) {
    const cuerpo = (await respuesta.json().catch(() => ({}))) as { detail?: string };
    throw new Error(cuerpo.detail ?? `Error API ${respuesta.status}`);
  }

  return (await respuesta.json()) as T;
}

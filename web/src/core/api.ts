// Cliente HTTP para el backend. Capa: core/infraestructura.
import { supabase } from './supabase';

const apiUrl = import.meta.env.VITE_API_URL ?? 'http://localhost:8000';

async function obtenerToken() {
  const {
    data: { session },
  } = await supabase.auth.getSession();
  return session?.access_token;
}

async function manejarRespuesta<T>(respuesta: Response): Promise<T> {
  if (!respuesta.ok) {
    const cuerpo = (await respuesta.json().catch(() => ({}))) as { detail?: string };
    throw new Error(cuerpo.detail ?? `Error API ${respuesta.status}`);
  }
  if (respuesta.status === 204) return undefined as T;
  const tipo = respuesta.headers.get('content-type') ?? '';
  if (tipo.includes('application/json')) return (await respuesta.json()) as T;
  return (await respuesta.blob()) as T;
}

/** Petición autenticada JSON al backend. Usada por módulos de datos. */
export async function llamarApi<T>(ruta: string, opciones: RequestInit = {}): Promise<T> {
  const token = await obtenerToken();
  const respuesta = await fetch(`${apiUrl}${ruta}`, {
    ...opciones,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(opciones.headers ?? {}),
    },
  });
  return manejarRespuesta<T>(respuesta);
}

/** Descarga autenticada como Blob. Usada por QR de equipos. */
export async function descargarApi(ruta: string): Promise<Blob> {
  const token = await obtenerToken();
  const respuesta = await fetch(`${apiUrl}${ruta}`, {
    headers: token ? { Authorization: `Bearer ${token}` } : {},
  });
  return manejarRespuesta<Blob>(respuesta);
}

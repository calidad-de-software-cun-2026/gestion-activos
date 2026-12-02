// Hook de sesión web.
// Capa: módulo auth/estado; usado por router, layout y páginas protegidas.

import { useEffect, useRef, useState } from 'react';
import type { Session } from '@supabase/supabase-js';
import { supabase } from '../../core/supabase';
import { cerrarSesion, obtenerPerfil, type Perfil } from './auth.api';

export interface EstadoSesion {
  sesion: Session | null;
  perfil: Perfil | null;
  cargando: boolean;
  error: string | null;
}

const MENSAJE_DESACTIVADA = 'Tu cuenta está desactivada. Contacta al administrador.';

/**
 * Expone sesión, perfil y estado de carga. Usada por App y RutaProtegida (RF-01).
 * Solo vuelve a pedir el perfil cuando cambia el usuario: la renovación del token
 * (cada hora) no recarga la página ni saca al admin de donde está.
 */
export function useSesion(): EstadoSesion {
  const [estado, setEstado] = useState<EstadoSesion>({
    sesion: null,
    perfil: null,
    cargando: true,
    error: null,
  });
  const usuarioCargado = useRef<string | null>(null);
  const version = useRef(0);
  const mensajePendiente = useRef<string | null>(null);

  useEffect(() => {
    let montado = true;

    const procesar = async (sesion: Session | null) => {
      if (!montado) return;
      const usuarioId = sesion?.user.id ?? null;

      // Sin sesión: limpiar, conservando el aviso si el cierre fue por cuenta desactivada.
      if (!usuarioId) {
        usuarioCargado.current = null;
        version.current++;
        setEstado({ sesion: null, perfil: null, cargando: false, error: mensajePendiente.current });
        mensajePendiente.current = null;
        return;
      }

      // Mismo usuario (token renovado, etc.): solo actualizar la sesión.
      if (usuarioId === usuarioCargado.current) {
        setEstado((previo) => (previo.cargando ? previo : { ...previo, sesion }));
        return;
      }

      usuarioCargado.current = usuarioId;
      const miVersion = ++version.current;
      setEstado({ sesion, perfil: null, cargando: true, error: null });

      try {
        const perfil = await obtenerPerfil(usuarioId);
        if (!montado || miVersion !== version.current) return;

        if (!perfil) {
          // Regla RF-01: perfil vacío o inactivo cierra la sesión y avisa, sin bucles.
          mensajePendiente.current = MENSAJE_DESACTIVADA;
          usuarioCargado.current = null;
          await cerrarSesion();
          return;
        }
        setEstado({ sesion, perfil, cargando: false, error: null });
      } catch {
        if (!montado || miVersion !== version.current) return;
        usuarioCargado.current = null;
        mensajePendiente.current = 'No se pudo cargar el perfil. Revisa tu conexión.';
        await cerrarSesion();
      }
    };

    // INITIAL_SESSION llega como primer evento, así que no hace falta llamar getSession.
    const { data } = supabase.auth.onAuthStateChange((_evento, sesion) => {
      // Supabase recomienda no llamar a otros métodos suyos dentro del callback
      // (puede bloquearse); por eso se difiere con setTimeout.
      setTimeout(() => void procesar(sesion), 0);
    });

    return () => {
      montado = false;
      data.subscription.unsubscribe();
    };
  }, []);

  return estado;
}

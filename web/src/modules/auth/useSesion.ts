// Hook de sesión web.
// Capa: módulo auth/estado; usado por router, layout y páginas protegidas.

import { useEffect, useState } from 'react';
import type { Session } from '@supabase/supabase-js';
import { supabase } from '../../core/supabase';
import { cerrarSesion, obtenerPerfil, type Perfil } from './auth.api';

export interface EstadoSesion {
  sesion: Session | null;
  perfil: Perfil | null;
  cargando: boolean;
  error: string | null;
}

/** Expone sesión, perfil y estado de carga. Usada por App y RutaProtegida (RF-01). */
export function useSesion(): EstadoSesion {
  const [sesion, setSesion] = useState<Session | null>(null);
  const [perfil, setPerfil] = useState<Perfil | null>(null);
  const [cargando, setCargando] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let activo = true;

    const cargar = async (sesionActual: Session | null) => {
      if (!activo) return;
      setSesion(sesionActual);
      setError(null);

      if (!sesionActual?.user) {
        setPerfil(null);
        setCargando(false);
        return;
      }

      try {
        const perfilActual = await obtenerPerfil(sesionActual.user.id);
        if (!activo) return;
        if (!perfilActual) {
          // Regla RF-01: perfil vacío/inactivo no debe entrar en bucle.
          setPerfil(null);
          setCargando(false);
          await cerrarSesion();
          setError('Tu cuenta está desactivada. Contacta al administrador.');
          return;
        }
        setPerfil(perfilActual);
      } catch {
        if (!activo) return;
        setPerfil(null);
        setError('No se pudo cargar el perfil.');
      } finally {
        if (activo) setCargando(false);
      }
    };

    supabase.auth.getSession().then(({ data }) => {
      void cargar(data.session);
    });

    const { data: subscripcion } = supabase.auth.onAuthStateChange((_evento, sesionNueva) => {
      setCargando(true);
      void cargar(sesionNueva);
    });

    return () => {
      activo = false;
      subscripcion.subscription.unsubscribe();
    };
  }, []);

  return { sesion, perfil, cargando, error };
}

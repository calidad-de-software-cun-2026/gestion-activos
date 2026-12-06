// Perfil del usuario con sesión dentro de las páginas. Capa: shared/layout.
import { useOutletContext } from 'react-router-dom';
import type { Perfil } from '../../modules/auth/auth.api';

/** El layout lo comparte con sus páginas por el contexto del Outlet. */
export function usePerfil(): Perfil {
  return useOutletContext<Perfil>();
}

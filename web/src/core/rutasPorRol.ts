// Página de inicio de cada rol en la web. Capa: core/routing (RF-01).
import type { Rol } from '../modules/auth/auth.api';

/** A dónde va cada rol al entrar o al abrir una página que no es suya. */
export function inicioDeRol(rol: Rol): string {
  switch (rol) {
    case 'admin':
      return '/';
    case 'tecnico':
      return '/tecnico/tickets';
    case 'empleado':
      return '/empleado/equipos';
  }
}

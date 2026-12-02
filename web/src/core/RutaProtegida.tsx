// Guardia de rutas por sesión y rol.
// Capa: core/routing; usada por App para proteger páginas.

import { Navigate, Outlet } from 'react-router-dom';
import type { EstadoSesion } from '../modules/auth/useSesion';

/** Protege rutas según sesión, perfil y rol. Usada por definición de rutas (RF-01). */
export function RutaProtegida({
  estado,
  rolesPermitidos,
}: {
  estado: EstadoSesion;
  rolesPermitidos?: Array<'admin' | 'tecnico' | 'empleado'>;
}) {
  if (estado.cargando) {
    return <div className="p-8 text-[var(--texto-secundario)]">Cargando...</div>;
  }

  if (!estado.sesion) {
    return <Navigate to="/login" replace />;
  }

  if (!estado.perfil) {
    return <Navigate to="/login" replace state={{ error: estado.error }} />;
  }

  if (rolesPermitidos && !rolesPermitidos.includes(estado.perfil.rol)) {
    return <Navigate to="/sin-acceso" replace />;
  }

  return <Outlet />;
}

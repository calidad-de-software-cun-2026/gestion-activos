// Guardia de rutas por sesión y rol.
// Capa: core/routing; usada por App para proteger páginas.

import { Navigate, Outlet } from 'react-router-dom';
import type { EstadoSesion } from '../modules/auth/useSesion';
import { inicioDeRol } from './rutasPorRol';

/** Protege rutas según sesión, perfil y rol. Usada por definición de rutas (RF-01). */
export function RutaProtegida({
  estado,
  rolesPermitidos,
}: {
  estado: EstadoSesion;
  rolesPermitidos?: Array<'admin' | 'tecnico' | 'empleado'>;
}) {
  if (estado.cargando) {
    return <div className="p-8 text-texto-secundario">Cargando...</div>;
  }

  if (!estado.sesion) {
    return <Navigate to="/login" replace />;
  }

  if (!estado.perfil) {
    return <Navigate to="/login" replace state={{ error: estado.error }} />;
  }

  // Cada rol tiene su propia parte de la web: si abre una ruta ajena, va a su inicio.
  if (rolesPermitidos && !rolesPermitidos.includes(estado.perfil.rol)) {
    return <Navigate to={inicioDeRol(estado.perfil.rol)} replace />;
  }

  return <Outlet />;
}

// Guardia de rutas por sesión y rol.
// Capa: core/routing; usada por App para proteger páginas.

import { Navigate, Outlet, useLocation } from 'react-router-dom';
import type { EstadoSesion } from '../modules/auth/useSesion';
import { inicioDeRol } from './rutasPorRol';
import { CargandoPantalla } from '../shared/ui/CargandoPantalla';

/** Ruta donde el usuario cambia su contraseña obligatoria. */
export const RUTA_CAMBIO_CONTRASENA = '/cambiar-contrasena';

/** Protege rutas según sesión, perfil y rol. Usada por definición de rutas (RF-01). */
export function RutaProtegida({
  estado,
  rolesPermitidos,
}: {
  estado: EstadoSesion;
  rolesPermitidos?: Array<'admin' | 'tecnico' | 'empleado'>;
}) {
  const { pathname } = useLocation();

  if (estado.cargando) {
    return <CargandoPantalla />;
  }

  if (!estado.sesion) {
    return <Navigate to="/login" replace />;
  }

  if (!estado.perfil) {
    return <Navigate to="/login" replace state={{ error: estado.error }} />;
  }

  // Primer ingreso: no se puede usar el sistema sin cambiar la contraseña.
  if (estado.perfil.debe_cambiar_contrasena && pathname !== RUTA_CAMBIO_CONTRASENA) {
    return <Navigate to={RUTA_CAMBIO_CONTRASENA} replace />;
  }

  // Ya la cambió: la pantalla de cambio deja de tener sentido.
  if (!estado.perfil.debe_cambiar_contrasena && pathname === RUTA_CAMBIO_CONTRASENA) {
    return <Navigate to={inicioDeRol(estado.perfil.rol)} replace />;
  }

  // Cada rol tiene su propia parte de la web: si abre una ruta ajena, va a su inicio.
  if (rolesPermitidos && !rolesPermitidos.includes(estado.perfil.rol)) {
    return <Navigate to={inicioDeRol(estado.perfil.rol)} replace />;
  }

  return <Outlet />;
}

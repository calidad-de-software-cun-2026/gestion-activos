// Catálogos y utilidades del módulo usuarios. Capa: módulo usuarios (RF-02).
import type { Rol } from './usuarios.api';

export const ROLES: Rol[] = ['admin', 'tecnico', 'empleado'];
/** Mismo rango que valida el backend (UsuarioCrear). */
export const MIN_CONTRASENA = 12;
export const MAX_CONTRASENA = 128;
export const NOMBRE_ROL: Record<Rol, string> = {
  admin: 'Administrador',
  tecnico: 'Técnico',
  empleado: 'Empleado',
};

/** Contraseña temporal aleatoria de MIN_CONTRASENA caracteres. Usada por DialogoUsuario. */
export function generarContrasena() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%';
  const arr = crypto.getRandomValues(new Uint32Array(MIN_CONTRASENA));
  let out = '';
  for (let i = 0; i < MIN_CONTRASENA; i++) out += chars[arr[i] % chars.length];
  return out;
}

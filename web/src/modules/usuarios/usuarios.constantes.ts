// Catálogos y utilidades del módulo usuarios. Capa: módulo usuarios (RF-02).
import type { Rol } from './usuarios.api';

export const ROLES: Rol[] = ['admin', 'tecnico', 'empleado'];
export const NOMBRE_ROL: Record<Rol, string> = {
  admin: 'Administrador',
  tecnico: 'Técnico',
  empleado: 'Empleado',
};

/** Contraseña temporal aleatoria de 12 caracteres. Usada por DialogoUsuario. */
export function generarContrasena() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%';
  const arr = crypto.getRandomValues(new Uint32Array(12));
  let out = '';
  for (let i = 0; i < 12; i++) out += chars[arr[i] % chars.length];
  return out;
}

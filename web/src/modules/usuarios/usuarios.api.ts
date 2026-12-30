// API de usuarios. Capa: módulo usuarios; usa backend admin.
import { llamarApi } from '../../core/api';

export type Rol = 'admin' | 'tecnico' | 'empleado';
export interface Usuario {
  id: string;
  nombre: string;
  correo: string;
  rol: Rol;
  activo: boolean;
  creado_en: string;
}

export interface UsuarioCrear {
  nombre: string;
  correo: string;
  rol: Rol;
  contrasena: string;
}

export interface UsuarioActualizar {
  nombre?: string;
  rol?: Rol;
}

/** Lista usuarios. Usado por UsuariosPagina. */
export const listarUsuarios = () => llamarApi<Usuario[]>('/usuarios');
/** Crea usuario. */
export const crearUsuario = (datos: UsuarioCrear) =>
  llamarApi<Usuario>('/usuarios', { method: 'POST', body: JSON.stringify(datos) });
/** Actualiza usuario. */
export const actualizarUsuario = (id: string, datos: UsuarioActualizar) =>
  llamarApi<Usuario>(`/usuarios/${id}`, { method: 'PATCH', body: JSON.stringify(datos) });
/** Desactiva usuario. */
export const desactivarUsuario = (id: string) =>
  llamarApi<{ ok: boolean }>(`/usuarios/${id}/desactivar`, { method: 'POST' });
/** Activa usuario. */
export const activarUsuario = (id: string) =>
  llamarApi<{ ok: boolean }>(`/usuarios/${id}/activar`, { method: 'POST' });
/** Restablece contraseña temporal de un usuario. Retorna la contraseña generada. */
export const restablecerContrasena = (id: string) =>
  llamarApi<{ contrasena_temporal: string }>(`/usuarios/${id}/restablecer-contrasena`, {
    method: 'POST',
  });

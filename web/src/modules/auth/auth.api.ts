// API de autenticación web.
// Capa: módulo auth/datos; usada por hooks y pantallas de auth.

import { supabase } from '../../core/supabase';

export type Rol = 'admin' | 'tecnico' | 'empleado';

export interface Perfil {
  id: string;
  nombre: string;
  rol: Rol;
  activo: boolean;
  /** true = debe cambiar la contraseña antes de usar el sistema. */
  debe_cambiar_contrasena?: boolean;
}

/** Inicia sesión con correo y contraseña. Usada por LoginPagina (RF-01). */
export async function iniciarSesion(correo: string, contrasena: string) {
  const { error } = await supabase.auth.signInWithPassword({
    email: correo,
    password: contrasena,
  });
  if (error) throw error;
}

/** Cierra la sesión actual. Usada por layout y pantallas de acceso (RF-01). */
export async function cerrarSesion() {
  const { error } = await supabase.auth.signOut();
  if (error) throw error;
}

/** Obtiene el perfil del usuario autenticado. Usada por useSesion (RF-01). */
export async function obtenerPerfil(usuarioId: string): Promise<Perfil | null> {
  const { data, error } = await supabase
    .from('perfiles')
    .select('id, nombre, rol, activo, debe_cambiar_contrasena')
    .eq('id', usuarioId)
    .maybeSingle();

  if (error) throw error;
  return (data as Perfil | null) ?? null;
}

/** Cambia la contraseña y quita la marca de cambio obligatorio. Usada al primer ingreso. */
export async function cambiarContrasena(usuarioId: string, nueva: string) {
  const { error } = await supabase.auth.updateUser({ password: nueva });
  if (error) throw error;

  const { error: errorPerfil } = await supabase
    .from('perfiles')
    .update({ debe_cambiar_contrasena: false })
    .eq('id', usuarioId);
  if (errorPerfil) throw errorPerfil;
}

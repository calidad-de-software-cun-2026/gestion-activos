// Hooks de usuarios. Capa: módulo usuarios; TanStack Query.
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  activarUsuario,
  actualizarUsuario,
  crearUsuario,
  desactivarUsuario,
  listarUsuarios,
  restablecerContrasena,
  type UsuarioActualizar,
  type UsuarioCrear,
} from './usuarios.api';

const LLAVE = ['usuarios'] as const;

/** Consulta usuarios. */
export function useUsuarios() {
  return useQuery({ queryKey: LLAVE, queryFn: listarUsuarios });
}

function useInvalidar() {
  const qc = useQueryClient();
  return () => qc.invalidateQueries({ queryKey: LLAVE });
}

/** Crea usuario y refresca lista. */
export function useCrearUsuario() {
  const invalidar = useInvalidar();
  return useMutation({ mutationFn: (d: UsuarioCrear) => crearUsuario(d), onSuccess: invalidar });
}
/** Actualiza usuario y refresca lista. */
export function useActualizarUsuario() {
  const invalidar = useInvalidar();
  return useMutation({
    mutationFn: ({ id, datos }: { id: string; datos: UsuarioActualizar }) =>
      actualizarUsuario(id, datos),
    onSuccess: invalidar,
  });
}
/** Desactiva usuario y refresca lista. */
export function useDesactivarUsuario() {
  const invalidar = useInvalidar();
  return useMutation({ mutationFn: (id: string) => desactivarUsuario(id), onSuccess: invalidar });
}
/** Activa usuario y refresca lista. */
export function useActivarUsuario() {
  const invalidar = useInvalidar();
  return useMutation({ mutationFn: (id: string) => activarUsuario(id), onSuccess: invalidar });
}
/** Restablece contraseña temporal de un usuario. Retorna la contraseña generada. */
export function useRestablecerContrasena() {
  return useMutation({ mutationFn: (id: string) => restablecerContrasena(id) });
}

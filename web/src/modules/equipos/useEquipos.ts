// Hooks de equipos. Capa: módulo equipos.
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  actualizarEquipo,
  crearEquipo,
  listarEmpleadosActivos,
  listarEquipos,
  listarTodosLosEquipos,
  obtenerEquipo,
  obtenerQrEquipo,
  type EquipoCrear,
  type EstadoEquipo,
} from './equipos.api';

const LLAVE = ['equipos'] as const;
export const useEquipos = () =>
  useQuery({
    queryKey: [...LLAVE, 'todos'],
    queryFn: listarTodosLosEquipos,
  });
export const useEquiposPagina = (pagina: number) =>
  useQuery({
    queryKey: [...LLAVE, 'pagina', pagina],
    queryFn: () => listarEquipos(pagina),
  });
export const useEquipo = (id: string) =>
  useQuery({ queryKey: ['equipo', id], queryFn: () => obtenerEquipo(id), enabled: !!id });
export const useEmpleadosActivos = () =>
  useQuery({ queryKey: ['empleados-activos'], queryFn: listarEmpleadosActivos });

function useInv() {
  const qc = useQueryClient();
  return () => {
    qc.invalidateQueries({ queryKey: LLAVE });
    qc.invalidateQueries({ queryKey: ['equipo'] });
  };
}
export function useCrearEquipo() {
  const inv = useInv();
  return useMutation({ mutationFn: (d: EquipoCrear) => crearEquipo(d), onSuccess: inv });
}
export function useActualizarEquipo() {
  const inv = useInv();
  return useMutation({
    mutationFn: ({
      id,
      datos,
    }: {
      id: string;
      datos: Partial<EquipoCrear> & { estado?: EstadoEquipo; asignado_a?: string | null };
    }) => actualizarEquipo(id, datos),
    onSuccess: inv,
  });
}
export function useQrEquipo() {
  return useMutation({ mutationFn: (id: string) => obtenerQrEquipo(id) });
}

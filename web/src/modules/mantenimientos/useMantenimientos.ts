// Hooks de mantenimientos e historial. Capa: módulo mantenimientos (RF-09, RF-10).
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import {
  historialEquipo,
  registrarMantenimiento,
  editarMantenimiento,
  eliminarMantenimiento,
  listarTecnicosActivos,
  type DatosMantenimiento,
} from './mantenimientos.api';

export function useHistorialEquipo(equipoId: string) {
  return useQuery({
    queryKey: ['historial', equipoId],
    queryFn: () => historialEquipo(equipoId),
    enabled: !!equipoId,
  });
}

export function useTecnicosActivos() {
  return useQuery({
    queryKey: ['tecnicos-activos'],
    queryFn: () => listarTecnicosActivos(),
  });
}

export function useRegistrarMantenimiento() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: registrarMantenimiento,
    onSuccess: (_, vars) => {
      qc.invalidateQueries({ queryKey: ['historial', vars.equipo_id] });
      qc.invalidateQueries({ queryKey: ['reportes'] });
      qc.invalidateQueries({ queryKey: ['mis-mantenimientos'] });
    },
  });
}

export function useEditarMantenimiento(equipoId: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ id, datos }: { id: string; datos: DatosMantenimiento }) =>
      editarMantenimiento(id, datos),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['historial', equipoId] });
      qc.invalidateQueries({ queryKey: ['reportes'] });
    },
  });
}

export function useEliminarMantenimiento(equipoId: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: eliminarMantenimiento,
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['historial', equipoId] });
      qc.invalidateQueries({ queryKey: ['reportes'] });
    },
  });
}

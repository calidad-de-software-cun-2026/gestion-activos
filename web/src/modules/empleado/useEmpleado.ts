// Hooks del empleado. Capa: módulo empleado (RF-05).
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { crearTicket, listarMisEquipos } from './empleado.api';

export function useMisEquipos(usuarioId: string) {
  return useQuery({
    queryKey: ['mis-equipos', usuarioId],
    queryFn: () => listarMisEquipos(usuarioId),
    enabled: !!usuarioId,
  });
}

export function useCrearTicket() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: crearTicket,
    onSuccess: () => qc.invalidateQueries({ queryKey: ['tickets'] }),
  });
}

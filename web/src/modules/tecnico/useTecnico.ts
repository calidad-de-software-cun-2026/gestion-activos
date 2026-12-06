// Hooks del técnico. Capa: módulo tecnico (RF-07, RF-09).
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  cambiarEstadoTecnico,
  guardarAtencion,
  listarMisMantenimientos,
  subirFotoTicket,
  type DatosAtencion,
} from './tecnico.api';
import type { EstadoTicket } from '../tickets/tickets.api';
import { fechaLocalHoy } from '../mantenimientos/mantenimientos.reglas';

function useRefrescarTicket() {
  const qc = useQueryClient();
  return (ticketId: string) => {
    qc.invalidateQueries({ queryKey: ['tickets'] });
    qc.invalidateQueries({ queryKey: ['tickets', ticketId] });
    qc.invalidateQueries({ queryKey: ['tickets', ticketId, 'eventos'] });
  };
}

/** Guarda la atención y, si se pide, avanza el estado en la misma acción. */
export function useAtenderTicket() {
  const refrescar = useRefrescarTicket();
  return useMutation({
    mutationFn: async (v: { ticketId: string; datos?: DatosAtencion; estado?: EstadoTicket }) => {
      if (v.datos) await guardarAtencion(v.ticketId, v.datos);
      if (v.estado) await cambiarEstadoTecnico(v.ticketId, v.estado);
    },
    onSuccess: (_, v) => refrescar(v.ticketId),
  });
}

export function useSubirFoto(ticketId: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (archivo: File) => subirFotoTicket(ticketId, archivo),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['tickets', ticketId, 'fotos'] }),
  });
}

export function useMisMantenimientos(tecnicoId: string) {
  const hace30 = new Date();
  hace30.setDate(hace30.getDate() - 30);
  const desde = fechaLocalHoy(hace30);
  return useQuery({
    queryKey: ['mis-mantenimientos', tecnicoId, desde],
    queryFn: () => listarMisMantenimientos(tecnicoId, desde),
    enabled: !!tecnicoId,
  });
}

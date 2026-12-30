// Hooks de tickets web. Capa: módulo tickets.
import { useEffect } from 'react';
import { keepPreviousData, useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import type { Rol } from '../auth/auth.api';
import {
  actualizarEstadoAdmin,
  actualizarPrioridad,
  asignarAutomaticoTicket,
  asignarTicket,
  contarResumenAdmin,
  contarTicketsDeEmpleadoEnCurso,
  contarTicketsPendientes,
  devolverVencidosLazy,
  listarCargaTecnicos,
  listarEventosTicket,
  listarFotosTicket,
  listarTickets,
  listarTicketsDeEmpleado,
  listarTicketsDeTecnico,
  listarTodosLosTickets,
  obtenerTicket,
  type EstadoTicket,
  type FiltrosTickets,
  type PrioridadTicket,
} from './tickets.api';
import { supabase } from '../../core/supabase';

const LLAVE = ['tickets'] as const;

/** Refresca las consultas de tickets cuando Realtime avisa de un cambio. */
function useRealtimeTickets() {
  const qc = useQueryClient();
  useEffect(() => {
    const canalId = `tickets-${crypto.randomUUID()}`;
    const canal = supabase
      .channel(canalId)
      .on('postgres_changes', { event: '*', schema: 'public', table: 'tickets' }, () => {
        qc.invalidateQueries({ queryKey: LLAVE });
        qc.invalidateQueries({ queryKey: ['reportes'] });
      })
      .subscribe();
    return () => {
      supabase.removeChannel(canal);
    };
  }, [qc]);
}

export function useTickets() {
  useRealtimeTickets();
  return useQuery({
    queryKey: [...LLAVE, 'todos'],
    queryFn: listarTodosLosTickets,
  });
}

/** Conteos del dashboard admin sin traer filas. */
export function useResumenAdmin() {
  useRealtimeTickets();
  return useQuery({ queryKey: [...LLAVE, 'resumen-admin'], queryFn: contarResumenAdmin });
}

/** Tickets propios del empleado, filtrados en servidor. */
export function useTicketsEmpleado(usuarioId: string, vista: 'en_curso' | 'cerrados') {
  useRealtimeTickets();
  return useQuery({
    queryKey: [...LLAVE, 'empleado', usuarioId, vista],
    queryFn: () => listarTicketsDeEmpleado(usuarioId, vista),
    enabled: !!usuarioId,
  });
}

/** Cantidad de tickets propios del empleado que aún no cerró. */
export function useContadorTicketsEmpleado(usuarioId: string) {
  useRealtimeTickets();
  return useQuery({
    queryKey: [...LLAVE, 'empleado', usuarioId, 'conteo'],
    queryFn: () => contarTicketsDeEmpleadoEnCurso(usuarioId),
    enabled: !!usuarioId,
  });
}

/** Tickets asignados al técnico, filtrados en servidor. */
export function useTicketsTecnico(tecnicoId: string, vista: 'pendientes' | 'resueltos') {
  useRealtimeTickets();
  return useQuery({
    queryKey: [...LLAVE, 'tecnico', tecnicoId, vista],
    queryFn: () => listarTicketsDeTecnico(tecnicoId, vista),
    enabled: !!tecnicoId,
  });
}

/** Número de tickets que el rol debe atender. Lo usa el menú lateral. */
export function useContadorTickets(rol: Rol, usuarioId: string) {
  useRealtimeTickets();
  return useQuery({
    queryKey: [...LLAVE, 'contador', rol, usuarioId],
    queryFn: () => contarTicketsPendientes(rol, usuarioId),
  });
}

export function useTicketsPagina(
  pagina: number,
  porPagina: number = 20,
  filtros: FiltrosTickets = {},
) {
  useRealtimeTickets();
  return useQuery({
    queryKey: [...LLAVE, 'pagina', pagina, porPagina, filtros],
    queryFn: async () => {
      // Lazy solo en el flujo admin paginado (evita RPC fallida por rol en empleado/técnico).
      await devolverVencidosLazy();
      return listarTickets(pagina, porPagina, filtros);
    },
    // Mantiene la página anterior visible mientras llega la nueva.
    placeholderData: keepPreviousData,
  });
}

export function useTicket(id: string) {
  return useQuery({ queryKey: ['tickets', id], queryFn: () => obtenerTicket(id), enabled: !!id });
}

export function useEventosTicket(id: string) {
  return useQuery({
    queryKey: ['tickets', id, 'eventos'],
    queryFn: () => listarEventosTicket(id),
    enabled: !!id,
  });
}

export function useFotosTicket(id: string) {
  return useQuery({
    queryKey: ['tickets', id, 'fotos'],
    queryFn: () => listarFotosTicket(id),
    enabled: !!id,
  });
}

export function useCargaTecnicos() {
  return useQuery({ queryKey: ['carga-tecnicos'], queryFn: listarCargaTecnicos });
}

export function useAsignarTicket() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ ticketId, tecnicoId }: { ticketId: string; tecnicoId: string }) =>
      asignarTicket(ticketId, tecnicoId),
    onSuccess: (_, vars) => {
      qc.invalidateQueries({ queryKey: ['tickets'] });
      qc.invalidateQueries({ queryKey: ['tickets', vars.ticketId] });
      qc.invalidateQueries({ queryKey: ['tickets', vars.ticketId, 'eventos'] });
      qc.invalidateQueries({ queryKey: ['reportes'] });
    },
  });
}

export function useAsignarAutomatico() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (ticketId: string) => asignarAutomaticoTicket(ticketId),
    onSuccess: (_, ticketId) => {
      qc.invalidateQueries({ queryKey: ['tickets'] });
      qc.invalidateQueries({ queryKey: ['tickets', ticketId] });
      qc.invalidateQueries({ queryKey: ['tickets', ticketId, 'eventos'] });
      qc.invalidateQueries({ queryKey: ['reportes'] });
    },
  });
}

export function useActualizarPrioridad() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ ticketId, prioridad }: { ticketId: string; prioridad: PrioridadTicket }) =>
      actualizarPrioridad(ticketId, prioridad),
    onSuccess: (_, vars) => {
      qc.invalidateQueries({ queryKey: ['tickets'] });
      qc.invalidateQueries({ queryKey: ['tickets', vars.ticketId] });
      qc.invalidateQueries({ queryKey: ['reportes'] });
    },
  });
}

export function useActualizarEstadoAdmin() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: ({ ticketId, estado }: { ticketId: string; estado: EstadoTicket }) =>
      actualizarEstadoAdmin(ticketId, estado),
    onSuccess: (_, vars) => {
      qc.invalidateQueries({ queryKey: ['tickets'] });
      qc.invalidateQueries({ queryKey: ['tickets', vars.ticketId] });
      qc.invalidateQueries({ queryKey: ['tickets', vars.ticketId, 'eventos'] });
      qc.invalidateQueries({ queryKey: ['reportes'] });
    },
  });
}

// Hooks de tickets web. Capa: módulo tickets.
import { useEffect } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  actualizarEstadoAdmin,
  actualizarPrioridad,
  asignarAutomaticoTicket,
  asignarTicket,
  listarCargaTecnicos,
  listarEventosTicket,
  listarFotosTicket,
  listarTickets,
  obtenerTicket,
  type EstadoTicket,
  type PrioridadTicket,
} from './tickets.api';
import { supabase } from '../../core/supabase';

const LLAVE = ['tickets'] as const;

export function useTickets() {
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

  return useQuery({ queryKey: LLAVE, queryFn: listarTickets });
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

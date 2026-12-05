// API de tickets web. Capa: módulo tickets.
import { llamarApi } from '../../core/api';
import { supabase } from '../../core/supabase';

export type EstadoTicket = 'abierto' | 'asignado' | 'en_proceso' | 'resuelto' | 'cerrado';
export type PrioridadTicket = 'baja' | 'media' | 'alta';

export interface Ticket {
  id: string;
  equipo_id: string;
  creado_por: string;
  tecnico_id: string | null;
  estado: EstadoTicket;
  prioridad: PrioridadTicket;
  descripcion: string;
  diagnostico: string | null;
  solucion: string | null;
  fecha_atencion: string | null;
  creado_en: string;
  actualizado_en: string;
  actualizado_por: string | null;
  cerrado_en: string | null;
  equipo?: { codigo: string; tipo: string; marca: string | null; modelo: string | null } | null;
  creador?: { nombre: string } | null;
  tecnico?: { nombre: string } | null;
}

export interface TicketEvento {
  id: string;
  ticket_id: string;
  autor_id: string;
  nota: string;
  estado_anterior: EstadoTicket | null;
  estado_nuevo: EstadoTicket;
  creado_en: string;
  autor?: { nombre: string } | null;
}

export interface TicketFoto {
  id: string;
  ticket_id: string;
  ruta: string;
  creado_en: string;
}

export interface TecnicoCarga {
  id: string;
  nombre: string;
  activos: number;
}

function msgErr(e: unknown, fallback: string) {
  if (e && typeof e === 'object' && 'message' in e)
    return String((e as { message: string }).message);
  return fallback;
}

export async function listarTickets(): Promise<Ticket[]> {
  const { data, error } = await supabase
    .from('tickets')
    .select(
      '*, equipo:equipos!tickets_equipo_id_fkey(codigo, tipo, marca, modelo), creador:perfiles!tickets_creado_por_fkey(nombre), tecnico:perfiles!tickets_tecnico_id_fkey(nombre)',
    )
    .order('creado_en', { ascending: false });
  if (error) throw new Error(msgErr(error, 'No se pudieron cargar los tickets'));
  return (data ?? []) as Ticket[];
}

export async function obtenerTicket(id: string): Promise<Ticket> {
  const { data, error } = await supabase
    .from('tickets')
    .select(
      '*, equipo:equipos!tickets_equipo_id_fkey(codigo, tipo, marca, modelo), creador:perfiles!tickets_creado_por_fkey(nombre), tecnico:perfiles!tickets_tecnico_id_fkey(nombre)',
    )
    .eq('id', id)
    .single();
  if (error) throw new Error(msgErr(error, 'No se pudo cargar el ticket'));
  return data as Ticket;
}

export async function listarEventosTicket(ticketId: string): Promise<TicketEvento[]> {
  const { data, error } = await supabase
    .from('ticket_eventos')
    .select('*, autor:perfiles!ticket_eventos_autor_id_fkey(nombre)')
    .eq('ticket_id', ticketId)
    .order('creado_en', { ascending: true });
  if (error) throw new Error(msgErr(error, 'No se pudo cargar el seguimiento'));
  return (data ?? []) as TicketEvento[];
}

export async function listarFotosTicket(ticketId: string): Promise<{ id: string; url: string }[]> {
  const { data, error } = await supabase.from('ticket_fotos').select('*').eq('ticket_id', ticketId);
  if (error) throw new Error(msgErr(error, 'No se pudieron cargar las fotos'));

  const fotos = (data ?? []) as TicketFoto[];
  const resultado = await Promise.all(
    fotos.map(async (f) => {
      const { data: sign } = await supabase.storage
        .from('fotos-tickets')
        .createSignedUrl(f.ruta, 3600);
      return { id: f.id, url: sign?.signedUrl ?? '' };
    }),
  );
  return resultado;
}

export async function listarCargaTecnicos(): Promise<TecnicoCarga[]> {
  return llamarApi<TecnicoCarga[]>('/tickets/carga-tecnicos');
}

export async function asignarTicket(ticketId: string, tecnicoId: string): Promise<Ticket> {
  return llamarApi<Ticket>(`/tickets/${ticketId}/asignar`, {
    method: 'POST',
    body: JSON.stringify({ tecnico_id: tecnicoId }),
  });
}

export async function asignarAutomaticoTicket(
  ticketId: string,
): Promise<{ ticket_id: string; tecnico_id: string; tecnico_nombre: string }> {
  return llamarApi<{ ticket_id: string; tecnico_id: string; tecnico_nombre: string }>(
    `/tickets/${ticketId}/asignar-auto`,
    {
      method: 'POST',
    },
  );
}

export async function actualizarPrioridad(
  ticketId: string,
  prioridad: PrioridadTicket,
): Promise<Ticket> {
  const { data, error } = await supabase
    .from('tickets')
    .update({ prioridad })
    .eq('id', ticketId)
    .select()
    .single();
  if (error) throw new Error(msgErr(error, 'No se pudo actualizar la prioridad'));
  return data as Ticket;
}

export async function actualizarEstadoAdmin(
  ticketId: string,
  estado: EstadoTicket,
): Promise<Ticket> {
  const { data, error } = await supabase
    .from('tickets')
    .update({ estado })
    .eq('id', ticketId)
    .select()
    .single();
  if (error) throw new Error(msgErr(error, 'No se pudo actualizar el estado'));
  return data as Ticket;
}

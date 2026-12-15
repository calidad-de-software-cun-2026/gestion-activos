// API de tickets web. Capa: módulo tickets.
import { llamarApi } from '../../core/api';
import { extraerMensaje } from '../../core/api.helpers';
import type { Rol } from '../auth/auth.api';
import { supabase } from '../../core/supabase';

/** Tope de filas para listas sin paginación. Evita traer toda la tabla. */
export const LIMITE_LISTA = 500;

/** Columnas y relaciones que necesita la web para pintar un ticket. */
const SELECT_TICKET =
  '*, equipo:equipos!tickets_equipo_id_fkey(codigo, tipo, marca, modelo), creador:perfiles!tickets_creado_por_fkey(nombre), tecnico:perfiles!tickets_tecnico_id_fkey(nombre)';

export type EstadoTicket = 'abierto' | 'asignado' | 'en_proceso' | 'resuelto' | 'cerrado';
export type PrioridadTicket = 'baja' | 'media' | 'alta';

/** Filtros que se aplican en el servidor al paginar tickets. */
export interface FiltrosTickets {
  /** 'pendientes', 'en_atencion', 'todos' o un EstadoTicket concreto. */
  estado?: string;
  /** 'todos' o una PrioridadTicket concreta. */
  prioridad?: string;
  /** Busca en la descripción del ticket y en el código del equipo. */
  busqueda?: string;
}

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
  fecha_seguimiento: string | null;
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
  /** False cuando el técnico ya llegó al máximo de tickets activos. */
  disponible: boolean;
}

/** Lista todos los tickets visibles por el usuario sin paginación. */
export async function listarTodosLosTickets(): Promise<Ticket[]> {
  await devolverVencidosLazy();
  const { data, error } = await supabase
    .from('tickets')
    .select(SELECT_TICKET)
    .order('creado_en', { ascending: false })
    .limit(LIMITE_LISTA);

  if (error) throw new Error(extraerMensaje(error, 'No se pudieron cargar los tickets'));
  return (data ?? []) as unknown as Ticket[];
}

/** Devuelve a la cola los tickets vencidos (lazy). Si falla, no rompe la pantalla. */
async function devolverVencidosLazy(): Promise<void> {
  const { error } = await supabase.rpc('devolver_tickets_vencidos', { p_horas: 4 });
  // Si la migración no está aplicada o el rol no es admin, ignoramos.
  void error;
}

/**
 * Lista una página de tickets con filtros aplicados en el servidor.
 * Ordena siempre por fecha de creación descendente (el más reciente primero)
 * y usa el id como desempate para que la paginación sea estable.
 */
export async function listarTickets(
  pagina: number = 1,
  porPagina: number = 20,
  filtros: FiltrosTickets = {},
): Promise<{ tickets: Ticket[]; total: number }> {
  await devolverVencidosLazy();
  const desde = (pagina - 1) * porPagina;
  const hasta = desde + porPagina - 1;

  let consulta = supabase.from('tickets').select(SELECT_TICKET, { count: 'exact' });

  if (filtros.estado === 'pendientes') {
    consulta = consulta.in('estado', ['abierto', 'asignado', 'en_proceso', 'resuelto']);
  } else if (filtros.estado === 'en_atencion') {
    consulta = consulta.in('estado', ['asignado', 'en_proceso']);
  } else if (filtros.estado && filtros.estado !== 'todos') {
    consulta = consulta.eq('estado', filtros.estado);
  }

  if (filtros.prioridad && filtros.prioridad !== 'todos') {
    consulta = consulta.eq('prioridad', filtros.prioridad);
  }

  const texto = filtros.busqueda?.trim();
  if (texto) {
    // El código del equipo vive en otra tabla: primero obtenemos los ids que coinciden.
    const { data: equipos, error: errorEquipos } = await supabase
      .from('equipos')
      .select('id')
      .ilike('codigo', `%${texto}%`)
      .limit(100);
    if (errorEquipos) {
      throw new Error(extraerMensaje(errorEquipos, 'No se pudieron buscar los equipos'));
    }

    const idsEquipos = (equipos ?? []).map((equipo) => equipo.id);
    // PostgREST interpreta comas, paréntesis y comillas como sintaxis: los quitamos del texto libre.
    const limpio = texto.replace(/[,()"]/g, '');
    const condiciones: string[] = [];
    if (limpio) condiciones.push(`descripcion.ilike.%${limpio}%`);
    if (idsEquipos.length > 0) condiciones.push(`equipo_id.in.(${idsEquipos.join(',')})`);

    if (condiciones.length === 0) return { tickets: [], total: 0 };
    consulta = consulta.or(condiciones.join(','));
  }

  const { data, error, count } = await consulta
    .order('creado_en', { ascending: false })
    .order('id', { ascending: false })
    .range(desde, hasta);

  if (error) throw new Error(extraerMensaje(error, 'No se pudieron cargar los tickets'));
  return {
    tickets: (data ?? []) as Ticket[],
    total: count ?? 0,
  };
}

/** Cuenta los tickets que el rol debe atender. Usa un conteo, no trae las filas. */
export async function contarTicketsPendientes(rol: Rol, usuarioId: string): Promise<number> {
  let consulta = supabase.from('tickets').select('id', { count: 'exact', head: true });

  if (rol === 'admin') {
    consulta = consulta.eq('estado', 'abierto').is('tecnico_id', null);
  } else if (rol === 'tecnico') {
    consulta = consulta.eq('tecnico_id', usuarioId).in('estado', ['asignado', 'en_proceso']);
  } else {
    consulta = consulta
      .eq('creado_por', usuarioId)
      .in('estado', ['abierto', 'asignado', 'en_proceso']);
  }

  const { count, error } = await consulta;
  if (error) throw new Error(extraerMensaje(error, 'No se pudieron contar los tickets'));
  return count ?? 0;
}

export async function obtenerTicket(id: string): Promise<Ticket> {
  const { data, error } = await supabase
    .from('tickets')
    .select(SELECT_TICKET)
    .eq('id', id)
    .single();
  if (error) throw new Error(extraerMensaje(error, 'No se pudo cargar el ticket'));
  return data as Ticket;
}

export async function listarEventosTicket(ticketId: string): Promise<TicketEvento[]> {
  const { data, error } = await supabase
    .from('ticket_eventos')
    .select('*, autor:perfiles!ticket_eventos_autor_id_fkey(nombre)')
    .eq('ticket_id', ticketId)
    .order('creado_en', { ascending: true });
  if (error) throw new Error(extraerMensaje(error, 'No se pudo cargar el seguimiento'));
  return (data ?? []) as TicketEvento[];
}

export async function listarFotosTicket(ticketId: string): Promise<{ id: string; url: string }[]> {
  const { data, error } = await supabase.from('ticket_fotos').select('*').eq('ticket_id', ticketId);
  if (error) throw new Error(extraerMensaje(error, 'No se pudieron cargar las fotos'));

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
  if (error) throw new Error(extraerMensaje(error, 'No se pudo actualizar la prioridad'));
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
  if (error) throw new Error(extraerMensaje(error, 'No se pudo actualizar el estado'));
  return data as Ticket;
}

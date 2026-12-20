// Datos del empleado en Supabase. Capa: módulo empleado (RF-05).
import { extraerMensaje } from '../../core/api.helpers';
import { supabase } from '../../core/supabase';
import type { Equipo } from '../equipos/equipos.api';
import type { PrioridadTicket } from '../tickets/tickets.api';

export async function listarMisEquipos(usuarioId: string): Promise<Equipo[]> {
  const { data, error: e } = await supabase
    .from('equipos')
    .select('*')
    .eq('asignado_a', usuarioId)
    .order('codigo');
  if (e) throw new Error(extraerMensaje(e, 'No se pudieron cargar tus equipos'));
  return (data ?? []) as Equipo[];
}

export interface NuevoTicket {
  equipo_id: string;
  creado_por: string;
  descripcion: string;
  prioridad: PrioridadTicket;
}

/** El ticket queda "abierto"; la BD pone las fechas y el primer evento del seguimiento. */
export async function crearTicket(datos: NuevoTicket): Promise<{ id: string }> {
  const { data, error: e } = await supabase
    .from('tickets')
    .insert({ ...datos, descripcion: datos.descripcion.trim() })
    .select('id')
    .single();
  if (e) throw new Error(extraerMensaje(e, 'No se pudo enviar el reporte'));
  return data as { id: string };
}

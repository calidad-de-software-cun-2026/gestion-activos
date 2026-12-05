// API de mantenimientos e historial. Capa: módulo mantenimientos (RF-09, RF-10).
import { supabase } from '../../core/supabase';
import type { TecnicoCarga } from '../tickets/tickets.api';

export type OrigenHistorial = 'mantenimiento' | 'ticket';
export type TipoMantenimiento = 'preventivo' | 'correctivo';

export interface EventoHistorial {
  fecha: string;
  origen: OrigenHistorial;
  tipo: string;
  titulo: string;
  detalle: string | null;
  responsable: string | null;
  referencia: string;
}

export interface Mantenimiento {
  id: string;
  equipo_id: string;
  tecnico_id: string;
  tipo: TipoMantenimiento;
  fecha: string;
  observaciones: string | null;
  registrado_por: string;
  creado_en: string;
  tecnico?: { nombre: string } | null;
}

function msgErr(e: unknown, fallback: string): string {
  if (e && typeof e === 'object' && 'message' in e) {
    return String((e as { message: string }).message);
  }
  return fallback;
}

export async function historialEquipo(equipoId: string): Promise<EventoHistorial[]> {
  const { data, error } = await supabase.rpc('historial_equipo', { p_equipo_id: equipoId });
  if (error) throw new Error(msgErr(error, 'No se pudo cargar el historial del equipo'));
  return (data ?? []) as EventoHistorial[];
}

export async function registrarMantenimiento(datos: {
  equipo_id: string;
  tecnico_id: string;
  tipo: TipoMantenimiento;
  fecha: string;
  observaciones?: string | null;
}): Promise<Mantenimiento> {
  const { data, error } = await supabase.from('mantenimientos').insert([datos]).select().single();
  if (error) throw new Error(msgErr(error, 'No se pudo registrar el mantenimiento'));
  return data as Mantenimiento;
}

/** Campos que el admin puede cambiar al editar (equipo, registrado_por y creado_en los fija la BD). */
export interface DatosMantenimiento {
  tecnico_id: string;
  tipo: TipoMantenimiento;
  fecha: string;
  observaciones?: string | null;
}

export async function editarMantenimiento(
  id: string,
  datos: DatosMantenimiento,
): Promise<Mantenimiento> {
  const { data, error } = await supabase
    .from('mantenimientos')
    .update(datos)
    .eq('id', id)
    .select()
    .single();
  if (error) throw new Error(msgErr(error, 'No se pudo actualizar el mantenimiento'));
  return data as Mantenimiento;
}

export async function eliminarMantenimiento(id: string): Promise<void> {
  const { error } = await supabase.from('mantenimientos').delete().eq('id', id);
  if (error) throw new Error(msgErr(error, 'No se pudo eliminar el mantenimiento'));
}

export async function listarTecnicosActivos(): Promise<TecnicoCarga[]> {
  const { data, error } = await supabase
    .from('perfiles')
    .select('id, nombre')
    .eq('rol', 'tecnico')
    .eq('activo', true)
    .order('nombre');
  if (error) throw new Error(msgErr(error, 'No se pudieron listar los técnicos'));
  return (data ?? []).map((d) => ({ id: d.id, nombre: d.nombre, activos: 0 }));
}

export async function obtenerMantenimiento(id: string): Promise<Mantenimiento> {
  const { data, error } = await supabase.from('mantenimientos').select('*').eq('id', id).single();
  if (error) throw new Error(msgErr(error, 'No se pudo cargar el mantenimiento'));
  return data as Mantenimiento;
}

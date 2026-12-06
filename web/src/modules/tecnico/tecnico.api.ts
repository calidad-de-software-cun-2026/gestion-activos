// Acciones del técnico en Supabase (igual que la app). Capa: módulo tecnico (RF-07, RF-09).
import { supabase } from '../../core/supabase';
import type { EstadoTicket } from '../tickets/tickets.api';
import type { TipoMantenimiento } from '../mantenimientos/mantenimientos.api';

const BUCKET = 'fotos-tickets';

function error(e: unknown, respaldo: string) {
  if (e && typeof e === 'object' && 'message' in e)
    return String((e as { message: string }).message);
  return respaldo;
}

export interface DatosAtencion {
  diagnostico: string;
  solucion: string;
  fecha_atencion: string | null;
}

/** Guarda diagnóstico, solución y fecha sin cambiar el estado. */
export async function guardarAtencion(ticketId: string, datos: DatosAtencion) {
  const { error: e } = await supabase.from('tickets').update(datos).eq('id', ticketId);
  if (e) throw new Error(error(e, 'No se pudo guardar la atención'));
}

/** La BD valida que la transición sea permitida para el técnico. */
export async function cambiarEstadoTecnico(ticketId: string, estado: EstadoTicket) {
  const { error: e } = await supabase.from('tickets').update({ estado }).eq('id', ticketId);
  if (e) throw new Error(error(e, 'No se pudo cambiar el estado'));
}

/** Sube la foto al bucket privado y registra la fila; si la BD la rechaza, borra el archivo. */
export async function subirFotoTicket(ticketId: string, archivo: File) {
  const extension = archivo.type === 'image/png' ? 'png' : 'jpg';
  const ruta = `tickets/${ticketId}/${Date.now()}.${extension}`;
  const { error: eSubida } = await supabase.storage
    .from(BUCKET)
    .upload(ruta, archivo, { contentType: archivo.type });
  if (eSubida) throw new Error(error(eSubida, 'No se pudo subir la foto'));
  const { error: eFila } = await supabase
    .from('ticket_fotos')
    .insert({ ticket_id: ticketId, ruta });
  if (eFila) {
    await supabase.storage.from(BUCKET).remove([ruta]);
    throw new Error(error(eFila, 'No se pudo guardar la foto'));
  }
}

export interface MantenimientoTecnico {
  id: string;
  equipo_id: string;
  tipo: TipoMantenimiento;
  fecha: string;
  observaciones: string | null;
  equipo?: { codigo: string; tipo: string } | null;
}

/** Mantenimientos del técnico en los últimos [dias] días, del más reciente al más antiguo. */
export async function listarMisMantenimientos(
  tecnicoId: string,
  desde: string,
): Promise<MantenimientoTecnico[]> {
  const { data, error: e } = await supabase
    .from('mantenimientos')
    .select(
      'id, equipo_id, tipo, fecha, observaciones, equipo:equipos!mantenimientos_equipo_id_fkey(codigo, tipo)',
    )
    .eq('tecnico_id', tecnicoId)
    .gte('fecha', desde)
    .order('fecha', { ascending: false })
    .order('creado_en', { ascending: false });
  if (e) throw new Error(error(e, 'No se pudieron cargar tus mantenimientos'));
  return (data ?? []) as unknown as MantenimientoTecnico[];
}

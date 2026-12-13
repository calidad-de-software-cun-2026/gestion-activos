// API de equipos. Capa: módulo equipos; Supabase directo + backend para QR.
import { descargarApi } from '../../core/api';
import { extraerMensaje } from '../../core/api.helpers';
import { supabase } from '../../core/supabase';

/** Tope de filas para listas sin paginación. Evita traer toda la tabla. */
export const LIMITE_LISTA = 500;

export type EstadoEquipo = 'disponible' | 'asignado' | 'en_mantenimiento' | 'dado_de_baja';
export interface Equipo {
  id: string;
  codigo: string;
  tipo: string;
  marca: string | null;
  modelo: string | null;
  serial: string | null;
  estado: EstadoEquipo;
  ubicacion: string | null;
  observaciones: string | null;
  asignado_a: string | null;
  creado_en: string;
  asignado?: { nombre: string } | null;
}
export interface EquipoCrear {
  tipo: string;
  marca?: string;
  modelo?: string;
  serial?: string;
  ubicacion?: string;
  observaciones?: string;
}
export interface EmpleadoOption {
  id: string;
  nombre: string;
}

/** Lista todos los equipos sin paginación. */
export async function listarTodosLosEquipos(): Promise<Equipo[]> {
  const { data, error } = await supabase
    .from('equipos')
    .select('*, asignado:perfiles!equipos_asignado_a_fkey(nombre)')
    .order('creado_en', { ascending: false })
    .limit(LIMITE_LISTA);

  if (error) throw new Error(extraerMensaje(error, 'No se pudieron cargar equipos'));
  return (data ?? []) as Equipo[];
}

/** Lista equipos con nombre de asignado, soportando paginación. */
export async function listarEquipos(
  pagina: number = 1,
  porPagina: number = 20,
): Promise<{ equipos: Equipo[]; total: number }> {
  const desde = (pagina - 1) * porPagina;
  const hasta = desde + porPagina - 1;

  const { data, error, count } = await supabase
    .from('equipos')
    .select('*, asignado:perfiles!equipos_asignado_a_fkey(nombre)', { count: 'exact' })
    .order('creado_en', { ascending: false })
    .range(desde, hasta);

  if (error) throw new Error(extraerMensaje(error, 'No se pudieron cargar equipos'));
  return {
    equipos: (data ?? []) as Equipo[],
    total: count ?? 0,
  };
}

/** Lista empleados activos para selector de asignación. */
export async function listarEmpleadosActivos(): Promise<EmpleadoOption[]> {
  const { data, error } = await supabase
    .from('perfiles')
    .select('id,nombre')
    .eq('rol', 'empleado')
    .eq('activo', true)
    .order('nombre');
  if (error) throw new Error(extraerMensaje(error, 'No se pudieron cargar empleados'));
  return (data ?? []) as EmpleadoOption[];
}

/** Crea equipo; no envía codigo (lo genera BD, RF-03). */
export async function crearEquipo(datos: EquipoCrear): Promise<Equipo> {
  const payload = {
    tipo: datos.tipo.trim(),
    marca: datos.marca?.trim() || null,
    modelo: datos.modelo?.trim() || null,
    serial: datos.serial?.trim() || null,
    ubicacion: datos.ubicacion?.trim() || null,
    observaciones: datos.observaciones?.trim() || null,
  };
  const { data, error } = await supabase.from('equipos').insert(payload).select('*').single();
  if (error) throw new Error(extraerMensaje(error, 'No se pudo crear el equipo'));
  return data as Equipo;
}

export type EquipoActualizar = Partial<EquipoCrear> & {
  estado?: EstadoEquipo;
  asignado_a?: string | null;
};

/** Actualiza equipo. */
export async function actualizarEquipo(id: string, datos: EquipoActualizar): Promise<Equipo> {
  const { data, error } = await supabase
    .from('equipos')
    .update(datos)
    .eq('id', id)
    .select('*')
    .single();
  if (error) throw new Error(extraerMensaje(error, 'No se pudo actualizar el equipo'));
  return data as Equipo;
}

/** Obtiene equipo por id. */
export async function obtenerEquipo(id: string): Promise<Equipo> {
  const { data, error } = await supabase
    .from('equipos')
    .select('*, asignado:perfiles!equipos_asignado_a_fkey(nombre)')
    .eq('id', id)
    .single();
  if (error) throw new Error(extraerMensaje(error, 'No se pudo cargar el equipo'));
  return data as Equipo;
}

/** Descarga QR PNG desde backend. */
export async function obtenerQrEquipo(id: string): Promise<Blob> {
  return descargarApi(`/equipos/${id}/qr`);
}

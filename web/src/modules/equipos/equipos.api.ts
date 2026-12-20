// API de equipos. Capa: módulo equipos; Supabase directo + backend para QR.
import { descargarApi } from '../../core/api';
import { extraerMensaje } from '../../core/api.helpers';
import { supabase } from '../../core/supabase';

/** Tope de filas para listas sin paginación. Evita traer toda la tabla. */
export const LIMITE_LISTA = 500;

/** Columnas y relaciones que necesita la web para pintar un equipo. */
const SELECT_EQUIPO = '*, asignado:perfiles!equipos_asignado_a_fkey(nombre)';

/** Escapa comodines de ILIKE para que la búsqueda trate %, _ y \ como texto literal. */
function escaparLike(valor: string): string {
  return valor.replace(/[\\%_]/g, (c) => `\\${c}`);
}

/** Quita caracteres que rompen la sintaxis .or() de PostgREST y aplica escape ILIKE. */
function sanitizarTextoOr(valor: string): string {
  return escaparLike(valor.replace(/[,()"]/g, ''));
}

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

/** Filtros que se aplican en el servidor al paginar equipos. */
export interface FiltrosEquipos {
  /** 'todos' o un EstadoEquipo concreto. */
  estado?: string;
  /** 'todos' o un tipo concreto. */
  tipo?: string;
  /** Busca por código, serial, marca, modelo o tipo. */
  busqueda?: string;
}

/** Lista todos los equipos sin paginación. */
export async function listarTodosLosEquipos(): Promise<Equipo[]> {
  const { data, error } = await supabase
    .from('equipos')
    .select(SELECT_EQUIPO)
    .order('creado_en', { ascending: false })
    .limit(LIMITE_LISTA);

  if (error) throw new Error(extraerMensaje(error, 'No se pudieron cargar equipos'));
  return (data ?? []) as Equipo[];
}

/**
 * Lista una página de equipos con filtros aplicados en el servidor.
 * Ordena siempre por fecha de creación descendente (el más reciente primero)
 * y usa el id como desempate para que la paginación sea estable.
 */
export async function listarEquipos(
  pagina: number = 1,
  porPagina: number = 20,
  filtros: FiltrosEquipos = {},
): Promise<{ equipos: Equipo[]; total: number }> {
  const desde = (pagina - 1) * porPagina;
  const hasta = desde + porPagina - 1;

  let consulta = supabase.from('equipos').select(SELECT_EQUIPO, { count: 'exact' });

  if (filtros.estado && filtros.estado !== 'todos') {
    consulta = consulta.eq('estado', filtros.estado);
  }
  if (filtros.tipo && filtros.tipo !== 'todos') {
    consulta = consulta.eq('tipo', filtros.tipo);
  }

  const texto = filtros.busqueda?.trim();
  if (texto) {
    // PostgREST interpreta comas, paréntesis y comillas como sintaxis: los quitamos del texto libre.
    const limpio = sanitizarTextoOr(texto);
    if (limpio) {
      consulta = consulta.or(
        `codigo.ilike.%${limpio}%,serial.ilike.%${limpio}%,marca.ilike.%${limpio}%,modelo.ilike.%${limpio}%,tipo.ilike.%${limpio}%`,
      );
    }
  }

  const { data, error, count } = await consulta
    .order('creado_en', { ascending: false })
    .order('id', { ascending: false })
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

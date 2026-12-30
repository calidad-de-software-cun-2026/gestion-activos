// Convierte el resumen del backend en filas para las barras. Capa: módulo reportes (RF-11).
import { obtenerEstadoEquipo, obtenerEstadoTicket } from '../../shared/ui/badge';
import type { FilaBarra } from './Barras';

export const PERIODOS = [7, 30, 90] as const;
export const PERIODO_POR_DEFECTO = 30;

/** Lee ?dias= de la URL; cualquier valor fuera de 7/30/90 vuelve a 30. */
export function periodoDesdeUrl(valor: string | null): number {
  const n = Number(valor);
  return (PERIODOS as readonly number[]).includes(n) ? n : PERIODO_POR_DEFECTO;
}

/** "1 día", "1,5 días", o "—" cuando no hubo cierres en el periodo (null no es 0). */
export function formatoHoras(horas: number | null): string {
  if (horas === null || horas === undefined) return '—';
  const dias = horas / 24;
  const texto = dias.toLocaleString('es-CO', { maximumFractionDigits: 1 });
  return `${texto} ${texto === '1' ? 'día' : 'días'}`;
}

const ORDEN_TICKETS = ['abierto', 'asignado', 'en_proceso', 'resuelto', 'cerrado'];
const ORDEN_EQUIPOS = ['disponible', 'asignado', 'en_mantenimiento', 'dado_de_baja'];
const PRIORIDADES: Record<string, { etiqueta: string; color: string }> = {
  alta: { etiqueta: 'Alta', color: 'bg-[#DC2626]' },
  media: { etiqueta: 'Media', color: 'bg-[#F59E0B]' },
  baja: { etiqueta: 'Baja', color: 'bg-[#9CA3AF]' },
};

export function filasTickets(datos: Record<string, number>): FilaBarra[] {
  return ORDEN_TICKETS.map((e) => {
    const cfg = obtenerEstadoTicket(e);
    return { clave: e, etiqueta: cfg.etiqueta, valor: datos[e] ?? 0, color: cfg.punto };
  });
}

export function filasEquipos(datos: Record<string, number>): FilaBarra[] {
  return ORDEN_EQUIPOS.map((e) => {
    const cfg = obtenerEstadoEquipo(e);
    return { clave: e, etiqueta: cfg.etiqueta, valor: datos[e] ?? 0, color: cfg.punto };
  });
}

export function filasPrioridad(datos: Record<string, number>): FilaBarra[] {
  return Object.entries(PRIORIDADES).map(([clave, p]) => ({
    clave,
    etiqueta: p.etiqueta,
    valor: datos[clave] ?? 0,
    color: p.color,
  }));
}

export function filasMantenimientos(datos: Record<string, number>): FilaBarra[] {
  return [
    {
      clave: 'preventivo',
      etiqueta: 'Preventivos',
      valor: datos.preventivo ?? 0,
      color: 'bg-primario',
    },
    {
      clave: 'correctivo',
      etiqueta: 'Correctivos',
      valor: datos.correctivo ?? 0,
      color: 'bg-[#F59E0B]',
    },
  ];
}

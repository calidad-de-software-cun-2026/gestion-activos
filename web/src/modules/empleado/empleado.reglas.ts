// Reglas del empleado en la web (las mismas de la app). Capa: módulo empleado (RF-05).
import type { Equipo } from '../equipos/equipos.api';

/** Mismo rango que la BD (0008). */
export const MIN_DESCRIPCION = 10;
export const MAX_DESCRIPCION = 1000;

/** null = el reporte se puede enviar. */
export function validarReporte(equipoId: string, descripcion: string) {
  if (!equipoId) return 'Elige el equipo que falla';
  const n = descripcion.trim().length;
  if (n < MIN_DESCRIPCION) return `Describe la falla con al menos ${MIN_DESCRIPCION} caracteres`;
  if (n > MAX_DESCRIPCION) return `La descripción no puede pasar de ${MAX_DESCRIPCION} caracteres`;
  return null;
}

/** No se reportan fallas de equipos dados de baja. */
export function equiposReportables(equipos: Equipo[]) {
  return equipos.filter((e) => e.estado !== 'dado_de_baja');
}

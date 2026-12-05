// API de reportes. Capa: módulo reportes (RF-11).
import { llamarApi } from '../../core/api';

export interface EquipoConMasTickets {
  id: string;
  codigo: string;
  tipo: string;
  marca: string | null;
  modelo: string | null;
  total: number;
}

export interface ResumenReporte {
  dias: number;
  tickets_por_estado: Record<string, number>;
  equipos_por_estado: Record<string, number>;
  pendientes_por_prioridad: Record<string, number>;
  creados_en_periodo: number;
  cerrados_en_periodo: number;
  horas_promedio_cierre: number | null;
  mantenimientos_en_periodo: Record<string, number>;
  equipos_con_mas_tickets: EquipoConMasTickets[];
}

export async function obtenerResumen(dias: number): Promise<ResumenReporte> {
  return llamarApi<ResumenReporte>(`/reportes/resumen?dias=${dias}`);
}

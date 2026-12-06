// Reglas del técnico en la web (las mismas de la app). Capa: módulo tecnico (RF-07).
// La BD tiene la última palabra; aquí solo se evita mandar lo que sabemos que rechazará.
import type { EstadoTicket, Ticket } from '../tickets/tickets.api';

/** Máximo de fotos por ticket (política de 0006). */
export const MAX_FOTOS = 5;
/** Límite del bucket (0003_storage.sql). */
export const MAX_BYTES_FOTO = 5 * 1024 * 1024;
export const TIPOS_FOTO = ['image/jpeg', 'image/png'];

/** El técnico solo avanza: asignado → en proceso → resuelto. No retrocede ni cierra. */
export function siguienteEstadoTecnico(estado: EstadoTicket): EstadoTicket | null {
  if (estado === 'asignado') return 'en_proceso';
  if (estado === 'en_proceso') return 'resuelto';
  return null;
}

/** Para resolver hacen falta diagnóstico y solución. */
export function puedeResolver(diagnostico: string, solucion: string) {
  return diagnostico.trim().length > 0 && solucion.trim().length > 0;
}

export type VistaTecnico = 'pendientes' | 'resueltos';
const TREINTA_DIAS = 30 * 24 * 60 * 60 * 1000;

/** "Por atender" (más antiguos primero) o "Resueltos" de los últimos 30 días (recientes primero). */
export function ticketsDelTecnico(
  tickets: Ticket[],
  tecnicoId: string,
  vista: VistaTecnico,
  ahora = new Date(),
): Ticket[] {
  const mios = tickets.filter((t) => t.tecnico_id === tecnicoId);
  if (vista === 'pendientes') {
    return mios
      .filter((t) => t.estado === 'asignado' || t.estado === 'en_proceso')
      .sort((a, b) => a.creado_en.localeCompare(b.creado_en));
  }
  const desde = ahora.getTime() - TREINTA_DIAS;
  return mios
    .filter(
      (t) =>
        (t.estado === 'resuelto' || t.estado === 'cerrado') &&
        new Date(t.actualizado_en).getTime() >= desde,
    )
    .sort((a, b) => b.actualizado_en.localeCompare(a.actualizado_en));
}

/** null = la foto se puede subir. */
export function validarFoto(archivo: { type: string; size: number }, cantidadActual: number) {
  if (cantidadActual >= MAX_FOTOS) return `Solo se permiten ${MAX_FOTOS} fotos por ticket`;
  if (!TIPOS_FOTO.includes(archivo.type)) return 'La foto debe ser JPG o PNG';
  if (archivo.size > MAX_BYTES_FOTO) return 'La foto pesa más de 5 MB';
  return null;
}

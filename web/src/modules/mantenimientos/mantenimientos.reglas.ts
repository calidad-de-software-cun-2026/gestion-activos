// Reglas de mantenimientos en el cliente. Capa: módulo mantenimientos (RF-09).
// Repiten las de la BD (0009) solo para avisar antes de enviar; la BD tiene la última palabra.

export const MAX_OBSERVACIONES = 1000;

/** Fecha de hoy en la zona horaria del usuario (aaaa-mm-dd). toISOString() usa UTC y, en
 * Colombia, después de las 7 p. m. daría la fecha de mañana. */
export function fechaLocalHoy(ahora: Date = new Date()): string {
  const mes = String(ahora.getMonth() + 1).padStart(2, '0');
  const dia = String(ahora.getDate()).padStart(2, '0');
  return `${ahora.getFullYear()}-${mes}-${dia}`;
}

/** Devuelve el mensaje de error, o null si los datos sirven. Usada por DialogoMantenimiento. */
export function validarMantenimiento(datos: {
  tecnicoId: string;
  fecha: string;
  observaciones: string;
  hoy: string;
}): string | null {
  if (!datos.tecnicoId) return 'Selecciona el técnico responsable';
  if (!datos.fecha) return 'Indica la fecha del mantenimiento';
  if (datos.fecha > datos.hoy) return 'La fecha del mantenimiento no puede ser futura';
  if (datos.observaciones.length > MAX_OBSERVACIONES) {
    return `Las observaciones no pueden superar los ${MAX_OBSERVACIONES} caracteres`;
  }
  return null;
}

/** Fecha para mostrar en el historial. Un mantenimiento solo tiene día y llega como medianoche
 * UTC: convertirlo a hora local lo correría al día anterior en Colombia, así que se toma el texto
 * tal cual. Un ticket sí tiene hora real y se muestra en hora local. */
export function fechaHistorial(fecha: string, origen: 'mantenimiento' | 'ticket'): string {
  if (origen === 'mantenimiento') {
    const [anio, mes, dia] = fecha.slice(0, 10).split('-');
    return `${dia}/${mes}/${anio}`;
  }
  return new Date(fecha).toLocaleString('es-CO', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

// Reglas de negocio y acciones admin de tickets. Capa: módulo tickets (RF-05).
export type EstadoTicket = 'abierto' | 'asignado' | 'en_proceso' | 'resuelto' | 'cerrado';

export interface AccionAdmin {
  clave: string;
  etiqueta: string;
  peligro?: boolean;
}

/** Devuelve las acciones disponibles para el admin según el estado del ticket. */
export function accionesAdmin(estado: EstadoTicket): AccionAdmin[] {
  switch (estado) {
    case 'abierto':
      return [
        { clave: 'asignar', etiqueta: 'Asignar técnico' },
        { clave: 'descartar', etiqueta: 'Descartar', peligro: true },
      ];
    case 'asignado':
    case 'en_proceso':
      return [{ clave: 'reasignar', etiqueta: 'Reasignar' }];
    case 'resuelto':
      return [
        { clave: 'devolver', etiqueta: 'Devolver al técnico' },
        { clave: 'cerrar', etiqueta: 'Cerrar ticket' },
      ];
    case 'cerrado':
      return [];
    default:
      return [];
  }
}

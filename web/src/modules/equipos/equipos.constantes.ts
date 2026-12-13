// Catálogos del módulo equipos. Capa: módulo equipos (RF-03).
/** Tipos más comunes en una empresa. El admin elige uno; "Otro" permite escribir. */
export const TIPOS_EQUIPO = [
  'Portátil',
  'Torre',
  'Todo en uno',
  'Monitor',
  'Tablet',
  'Impresora',
  'Escáner',
  'Proyector',
  'Teléfono IP',
  'Periféricos',
  'Router',
  'Switch',
  'UPS',
  'Cámara',
  'DVR',
  'NVR',
  'Datáfono',
  'Otro',
];
export const ESTADOS_EQUIPO = [
  'disponible',
  'asignado',
  'en_mantenimiento',
  'dado_de_baja',
] as const;
export const NOMBRE_ESTADO_EQUIPO: Record<string, string> = {
  disponible: 'Disponible',
  asignado: 'Asignado',
  en_mantenimiento: 'En mantenimiento',
  dado_de_baja: 'Dado de baja',
};

export type AccionEquipo = 'baja' | 'mantenimiento' | 'disponible' | 'devolver';

/** Texto de confirmación de cada acción sobre un equipo. Usada por EquiposPagina. */
export function mensajeAccionEquipo(accion: AccionEquipo, codigo: string) {
  switch (accion) {
    case 'baja':
      return `¿Dar de baja ${codigo}? Sus tickets abiertos se cerrarán automáticamente. Esta acción no se puede deshacer desde la interfaz.`;
    case 'mantenimiento':
      return `¿Enviar ${codigo} a mantenimiento?`;
    case 'disponible':
      return `¿Marcar ${codigo} como disponible?`;
    case 'devolver':
      return `¿Devolver ${codigo} y marcarlo disponible?`;
  }
}

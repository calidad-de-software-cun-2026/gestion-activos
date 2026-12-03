/* eslint-disable react-refresh/only-export-components */
// Badge/píldora de estado y prioridades. Capa: shared/ui (RF-03/RF-07).

const ESTADOS_EQUIPO = {
  disponible: {
    etiqueta: 'Disponible',
    clase: 'bg-equipo-disponible-fondo text-equipo-disponible-texto',
    punto: 'bg-equipo-disponible-punto',
  },
  asignado: {
    etiqueta: 'Asignado',
    clase: 'bg-equipo-asignado-fondo text-equipo-asignado-texto',
    punto: 'bg-equipo-asignado-punto',
  },
  en_mantenimiento: {
    etiqueta: 'En mantenimiento',
    clase: 'bg-equipo-en-mantenimiento-fondo text-equipo-en-mantenimiento-texto',
    punto: 'bg-equipo-en-mantenimiento-punto',
  },
  dado_de_baja: {
    etiqueta: 'Dado de baja',
    clase: 'bg-equipo-dado-de-baja-fondo text-equipo-dado-de-baja-texto',
    punto: 'bg-equipo-dado-de-baja-punto',
  },
} as const;

const ESTADOS_TICKET = {
  abierto: {
    etiqueta: 'Abierto',
    clase: 'bg-ticket-abierto-fondo text-ticket-abierto-texto',
    punto: 'bg-ticket-abierto-punto',
  },
  asignado: {
    etiqueta: 'Asignado',
    clase: 'bg-ticket-asignado-fondo text-ticket-asignado-texto',
    punto: 'bg-ticket-asignado-punto',
  },
  en_proceso: {
    etiqueta: 'En proceso',
    clase: 'bg-ticket-en-proceso-fondo text-ticket-en-proceso-texto',
    punto: 'bg-ticket-en-proceso-punto',
  },
  resuelto: {
    etiqueta: 'Resuelto',
    clase: 'bg-ticket-resuelto-fondo text-ticket-resuelto-texto',
    punto: 'bg-ticket-resuelto-punto',
  },
  cerrado: {
    etiqueta: 'Cerrado',
    clase: 'bg-ticket-cerrado-fondo text-ticket-cerrado-texto',
    punto: 'bg-ticket-cerrado-punto',
  },
} as const;

export type EstadoEquipo = keyof typeof ESTADOS_EQUIPO;
export type EstadoTicket = keyof typeof ESTADOS_TICKET;

export function obtenerEstadoEquipo(estado: string) {
  return (
    ESTADOS_EQUIPO[estado as EstadoEquipo] ?? {
      etiqueta: estado,
      clase: 'bg-hover-fila text-texto',
      punto: 'bg-texto-secundario',
    }
  );
}

export function obtenerEstadoTicket(estado: string) {
  return (
    ESTADOS_TICKET[estado as EstadoTicket] ?? {
      etiqueta: estado,
      clase: 'bg-hover-fila text-texto',
      punto: 'bg-texto-secundario',
    }
  );
}

export function BadgeEstadoEquipo({ estado }: { estado: string }) {
  const cfg = obtenerEstadoEquipo(estado);
  return (
    <span
      className={`inline-flex items-center gap-2 rounded-pildora px-2.5 py-1 text-[12px] font-medium ${cfg.clase}`}
    >
      <span className={`h-1.5 w-1.5 rounded-full ${cfg.punto}`} />
      {cfg.etiqueta}
    </span>
  );
}

/** Etiqueta de estado extendida para equipo o ticket (RF-03/RF-07). */
export function EtiquetaEstado({
  tipo = 'equipo',
  estado,
}: {
  tipo?: 'equipo' | 'ticket';
  estado: string;
}) {
  const cfg = tipo === 'ticket' ? obtenerEstadoTicket(estado) : obtenerEstadoEquipo(estado);
  return (
    <span
      className={`inline-flex items-center gap-2 rounded-pildora px-2.5 py-1 text-[12px] font-medium ${cfg.clase}`}
    >
      <span className={`h-1.5 w-1.5 rounded-full ${cfg.punto}`} />
      {cfg.etiqueta}
    </span>
  );
}

const PRIORIDADES = {
  baja: { etiqueta: 'Baja', punto: 'bg-[#9CA3AF]' },
  media: { etiqueta: 'Media', punto: 'bg-[#F59E0B]' },
  alta: { etiqueta: 'Alta', punto: 'bg-[#DC2626]' },
} as const;

/** Indicador de prioridad de ticket (RF-07). */
export function IndicadorPrioridad({ prioridad }: { prioridad: string }) {
  const p = PRIORIDADES[prioridad as keyof typeof PRIORIDADES] ?? {
    etiqueta: prioridad,
    punto: 'bg-texto-secundario',
  };
  return (
    <span className="inline-flex items-center gap-2 text-[14px] text-texto-secundario font-medium">
      <span className={`h-2 w-2 rounded-full ${p.punto}`} />
      {p.etiqueta}
    </span>
  );
}

export function Badge({
  children,
  tono = 'neutral',
}: {
  children: React.ReactNode;
  tono?: 'neutral' | 'exito';
}) {
  const clase =
    tono === 'exito'
      ? 'bg-equipo-disponible-fondo text-equipo-disponible-texto'
      : 'bg-hover-fila text-texto-secundario';
  return (
    <span className={`inline-flex rounded-pildora px-2.5 py-1 text-[12px] font-medium ${clase}`}>
      {children}
    </span>
  );
}

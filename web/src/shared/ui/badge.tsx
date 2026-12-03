// Badge/píldora de estado. Capa: shared/ui.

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

export type EstadoEquipo = keyof typeof ESTADOS_EQUIPO;

/** Mapea estado de equipo a etiqueta y colores. Usado por tabla de equipos. */
/* eslint-disable react-refresh/only-export-components */
export function obtenerEstadoEquipo(estado: string) {
  return (
    ESTADOS_EQUIPO[estado as EstadoEquipo] ?? {
      etiqueta: estado,
      clase: 'bg-hover-fila text-texto',
      punto: 'bg-texto-secundario',
    }
  );
}

/** Badge de estado de equipo con punto. Usado por RF-03. */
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

/** Badge genérico. */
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

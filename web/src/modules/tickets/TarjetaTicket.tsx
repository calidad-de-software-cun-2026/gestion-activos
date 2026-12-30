// Tarjetas de tickets para técnico y empleado. Capa: módulo tickets/presentación (RF-05, RF-07).
import { Link } from 'react-router-dom';
import { Card } from '../../shared/ui/card';
import { EtiquetaEstado, IndicadorPrioridad } from '../../shared/ui/badge';
import { Skeleton } from '../../shared/ui/skeleton';
import { EstadoVacio } from '../../shared/ui/vacio';
import { MenuAcciones, type AccionMenu } from '../../shared/ui/menuAcciones';
import { fechaHora } from '../../shared/formato';
import type { Ticket } from './tickets.api';

/** Una tarjeta que abre el detalle del ticket. */
export function TarjetaTicket({
  ticket,
  to,
  acciones = [],
}: {
  ticket: Ticket;
  to: string;
  acciones?: AccionMenu[];
}) {
  const tarjeta = (
    <Link
      to={to}
      className="block rounded-tarjeta focus-visible:outline-2 focus-visible:outline-primario"
    >
      <Card className="p-4 transition-all duration-200 ease-out hover:-translate-y-0.5 hover:shadow-[0_6px_16px_rgba(17,24,39,0.06)]">
        <div
          className={`flex flex-wrap items-center justify-between gap-2 ${acciones.length > 0 ? 'pr-10' : ''}`}
        >
          <div className="flex min-w-0 items-baseline gap-2">
            <span className="text-[15px] font-semibold text-texto">
              {ticket.equipo?.codigo ?? 'Equipo'}
            </span>
            <span className="truncate text-[13px] text-texto-secundario">
              {ticket.equipo?.tipo}
            </span>
          </div>
          <EtiquetaEstado tipo="ticket" estado={ticket.estado} />
        </div>
        <p className="mt-2 line-clamp-2 text-[14px] text-texto">{ticket.descripcion}</p>
        <div className="mt-3 flex flex-wrap items-center gap-x-4 gap-y-1 text-[12px] text-texto-secundario">
          <IndicadorPrioridad prioridad={ticket.prioridad} />
          <span>{fechaHora(ticket.creado_en)}</span>
          {ticket.tecnico?.nombre ? <span>Técnico: {ticket.tecnico.nombre}</span> : null}
        </div>
      </Card>
    </Link>
  );
  if (acciones.length === 0) return tarjeta;
  // El menú va fuera del enlace: un botón no puede ir dentro de otro control.
  return (
    <div className="relative">
      {tarjeta}
      <div className="absolute right-2 top-2">
        <MenuAcciones
          nombre={`el ticket de ${ticket.equipo?.codigo ?? 'equipo'}`}
          acciones={acciones}
        />
      </div>
    </div>
  );
}

/** Lista con estados de carga, error y vacío. */
export function ListaTickets({
  tickets,
  rutaDetalle,
  acciones,
  cargando,
  error,
  vacio,
}: {
  tickets: Ticket[];
  rutaDetalle: (t: Ticket) => string;
  /** Acciones del menú de cada tarjeta. */
  acciones?: (t: Ticket) => AccionMenu[];
  cargando?: boolean;
  error?: unknown;
  vacio: { titulo: string; descripcion?: string };
}) {
  if (cargando)
    return (
      <div className="space-y-3">
        <Skeleton className="h-28 w-full" />
        <Skeleton className="h-28 w-full" />
      </div>
    );
  if (error)
    return (
      <p className="text-[14px] text-error">
        {error instanceof Error ? error.message : 'No se pudieron cargar los tickets'}
      </p>
    );
  if (tickets.length === 0) return <EstadoVacio {...vacio} />;
  return (
    <div className="grid gap-3 xl:grid-cols-2">
      {tickets.map((t) => (
        <TarjetaTicket key={t.id} ticket={t} to={rutaDetalle(t)} acciones={acciones?.(t)} />
      ))}
    </div>
  );
}

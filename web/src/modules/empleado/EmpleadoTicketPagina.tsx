// Detalle de un reporte del empleado en la web. Capa: módulo empleado (RF-05, RF-10).
import { Link, useParams } from 'react-router-dom';
import { ArrowLeft, History } from 'lucide-react';
import { Skeleton } from '../../shared/ui/skeleton';
import { useTicket } from '../tickets/useTickets';
import { ResumenTicket } from '../tickets/ResumenTicket';
import { TicketFotos } from '../tickets/TicketFotos';
import { TicketSeguimiento } from '../tickets/TicketSeguimiento';

/** Ruta /empleado/tickets/:id. Solo lectura. */
export function EmpleadoTicketPagina() {
  const { id = '' } = useParams();
  const { data: ticket, isLoading, error } = useTicket(id);

  if (isLoading) return <Skeleton className="h-64 w-full" />;
  if (error || !ticket)
    return (
      <p className="text-[14px] text-error">
        {error instanceof Error ? error.message : 'No se encontró el ticket'}
      </p>
    );

  return (
    <div className="space-y-6">
      <Link
        to="/empleado/tickets"
        className="inline-flex items-center gap-1 text-[14px] text-texto-secundario hover:text-texto"
      >
        <ArrowLeft size={16} /> Mis tickets
      </Link>
      <div className="grid gap-6 lg:grid-cols-[1fr_340px]">
        <div className="space-y-6">
          <ResumenTicket ticket={ticket} mostrarAtencion />
          <TicketFotos ticketId={ticket.id} separado={false} />
        </div>
        <div className="space-y-6">
          <Link
            to={`/empleado/equipos/${ticket.equipo_id}/historial`}
            className="flex items-center gap-2 rounded-control border border-borde bg-superficie px-4 py-2.5 text-[14px] font-medium text-texto transition-colors hover:bg-hover-fila"
          >
            <History size={16} /> Historial del equipo
          </Link>
          <TicketSeguimiento ticketId={ticket.id} />
        </div>
      </div>
    </div>
  );
}

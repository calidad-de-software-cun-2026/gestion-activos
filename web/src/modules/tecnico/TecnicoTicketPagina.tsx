// Detalle y atención de un ticket del técnico en la web. Capa: módulo tecnico (RF-07, RF-09, RF-10).
import { Link, useParams } from 'react-router-dom';
import { ArrowLeft, History, Wrench } from 'lucide-react';
import { Card } from '../../shared/ui/card';
import { Skeleton } from '../../shared/ui/skeleton';
import { useTicket } from '../tickets/useTickets';
import { ResumenTicket } from '../tickets/ResumenTicket';
import { TicketFotos } from '../tickets/TicketFotos';
import { TicketSeguimiento } from '../tickets/TicketSeguimiento';
import { AtencionTicket } from './AtencionTicket';
import { siguienteEstadoTecnico } from './tecnico.reglas';

const enlaceSecundario =
  'flex items-center gap-2 rounded-control border border-borde bg-superficie px-4 py-2.5 text-[14px] font-medium text-texto transition-colors hover:bg-hover-fila';

/** Ruta /tecnico/tickets/:id. */
export function TecnicoTicketPagina() {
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
        to="/tecnico/tickets"
        className="inline-flex items-center gap-1 text-[14px] text-texto-secundario hover:text-texto"
      >
        <ArrowLeft size={16} /> Mis tickets
      </Link>
      <div className="grid gap-6 lg:grid-cols-[1fr_340px]">
        <div className="space-y-6">
          <ResumenTicket ticket={ticket} />
          <AtencionTicket key={ticket.id} ticket={ticket} />
          <TicketFotos
            ticketId={ticket.id}
            separado={false}
            puedeSubir={siguienteEstadoTecnico(ticket.estado) !== null}
          />
        </div>
        <div className="space-y-6">
          <Card className="space-y-2 p-6">
            <h2 className="mb-2 text-[16px] font-semibold text-texto">Equipo</h2>
            <Link
              to={`/tecnico/equipos/${ticket.equipo_id}/historial`}
              className={enlaceSecundario}
            >
              <History size={16} /> Historial del equipo
            </Link>
            <Link
              to={`/tecnico/mantenimientos/nuevo?equipo=${ticket.equipo_id}&tipo=correctivo`}
              className={enlaceSecundario}
            >
              <Wrench size={16} /> Registrar mantenimiento
            </Link>
          </Card>
          <TicketSeguimiento ticketId={ticket.id} />
        </div>
      </div>
    </div>
  );
}

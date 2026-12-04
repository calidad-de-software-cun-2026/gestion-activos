// Línea de tiempo de un ticket. Capa: módulo tickets/presentación (RF-05).
import { Card } from '../../shared/ui/card';
import { useEventosTicket } from './useTickets';

/** Eventos del ticket, del más antiguo al más reciente. Usada por TicketDetallePagina. */
export function TicketSeguimiento({ ticketId }: { ticketId: string }) {
  const { data: eventos = [] } = useEventosTicket(ticketId);
  return (
    <Card className="p-6">
      <h2 className="mb-4 text-[16px] font-semibold text-texto">Seguimiento</h2>
      <div className="space-y-4 border-l-2 border-borde pl-4">
        {eventos.map((ev) => (
          <div key={ev.id} className="relative">
            <div className="absolute -left-[21px] top-1.5 h-2.5 w-2.5 rounded-full bg-primario" />
            <div className="text-[14px] font-medium text-texto">{ev.nota}</div>
            <div className="text-[12px] text-texto-secundario">
              {ev.autor?.nombre ?? 'Sistema'} · {new Date(ev.creado_en).toLocaleString()}
            </div>
          </div>
        ))}
      </div>
    </Card>
  );
}

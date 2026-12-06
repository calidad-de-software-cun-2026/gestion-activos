// Datos principales de un ticket para técnico y empleado. Capa: módulo tickets/presentación.
import { Card } from '../../shared/ui/card';
import { EtiquetaEstado, IndicadorPrioridad } from '../../shared/ui/badge';
import { fechaHora } from '../../shared/formato';
import type { Ticket } from './tickets.api';

function Dato({ titulo, children }: { titulo: string; children: React.ReactNode }) {
  return (
    <div>
      <dt className="text-[12px] font-medium uppercase tracking-[0.04em] text-texto-secundario">
        {titulo}
      </dt>
      <dd className="mt-1 text-[14px] text-texto">{children}</dd>
    </div>
  );
}

/** [mostrarAtencion] agrega el diagnóstico y la solución (vista del empleado). */
export function ResumenTicket({
  ticket,
  mostrarAtencion = false,
}: {
  ticket: Ticket;
  mostrarAtencion?: boolean;
}) {
  const equipo = ticket.equipo;
  const descripcionEquipo = [equipo?.tipo, equipo?.marca, equipo?.modelo]
    .filter(Boolean)
    .join(' · ');
  return (
    <Card className="p-6">
      <div className="flex flex-wrap items-start justify-between gap-3">
        <div>
          <h1 className="text-[24px] font-semibold text-texto">{equipo?.codigo ?? 'Ticket'}</h1>
          <p className="text-[14px] text-texto-secundario">{descripcionEquipo}</p>
        </div>
        <EtiquetaEstado tipo="ticket" estado={ticket.estado} />
      </div>
      <p className="mt-4 whitespace-pre-line text-[15px] leading-relaxed text-texto">
        {ticket.descripcion}
      </p>
      <dl className="mt-6 grid grid-cols-2 gap-4 border-t border-borde pt-4 sm:grid-cols-4">
        <Dato titulo="Prioridad">
          <IndicadorPrioridad prioridad={ticket.prioridad} />
        </Dato>
        <Dato titulo="Reportado">{fechaHora(ticket.creado_en)}</Dato>
        <Dato titulo="Reportó">{ticket.creador?.nombre ?? '—'}</Dato>
        <Dato titulo="Técnico">{ticket.tecnico?.nombre ?? 'Sin asignar'}</Dato>
      </dl>
      {mostrarAtencion && (ticket.diagnostico || ticket.solucion) ? (
        <dl className="mt-4 grid gap-4 border-t border-borde pt-4 sm:grid-cols-2">
          <Dato titulo="Diagnóstico">{ticket.diagnostico ?? '—'}</Dato>
          <Dato titulo="Solución">{ticket.solucion ?? '—'}</Dato>
        </dl>
      ) : null}
    </Card>
  );
}

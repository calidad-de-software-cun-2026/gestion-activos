// Fotos de evidencia de un ticket. Capa: módulo tickets/presentación (RF-07).
import { useState } from 'react';
import { useFotosTicket } from './useTickets';

/** Miniaturas con visor ampliado. Usada por TicketDetallePagina. */
export function TicketFotos({ ticketId }: { ticketId: string }) {
  const { data: fotos = [] } = useFotosTicket(ticketId);
  const [fotoGrande, setFotoGrande] = useState<string | null>(null);
  if (fotos.length === 0) return null;

  return (
    <div className="mt-6 border-t border-borde pt-4">
      <h3 className="mb-3 text-[14px] font-medium text-texto">Fotos adjuntas</h3>
      <div className="flex flex-wrap gap-3">
        {fotos.map((f) => (
          <button key={f.id} type="button" onClick={() => setFotoGrande(f.url)}>
            <img
              src={f.url}
              alt="Evidencia del técnico"
              className="h-20 w-20 rounded-control border border-borde object-cover hover:opacity-90"
            />
          </button>
        ))}
      </div>
      {fotoGrande ? (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4"
          onClick={() => setFotoGrande(null)}
        >
          <img
            src={fotoGrande}
            alt="Evidencia ampliada"
            className="max-h-[90vh] max-w-[90vw] rounded-tarjeta object-contain"
          />
        </div>
      ) : null}
    </div>
  );
}

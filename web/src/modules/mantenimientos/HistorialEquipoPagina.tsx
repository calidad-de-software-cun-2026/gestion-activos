// Historial de un equipo para técnico y empleado. Capa: módulo mantenimientos (RF-10).
import { Link, useParams } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import { useEquipo } from '../equipos/useEquipos';
import { EtiquetaEstado } from '../../shared/ui/badge';
import { HistorialEquipo } from './HistorialEquipo';

/** Rutas /tecnico/equipos/:id/historial y /empleado/equipos/:id/historial. */
export function HistorialEquipoPagina({
  volver,
  rutaTicket,
}: {
  volver: { to: string; etiqueta: string };
  rutaTicket: ((ticketId: string) => string) | null;
}) {
  const { id = '' } = useParams();
  const { data: equipo } = useEquipo(id);
  return (
    <div className="space-y-6">
      <Link
        to={volver.to}
        className="inline-flex items-center gap-1 text-[14px] text-texto-secundario hover:text-texto"
      >
        <ArrowLeft size={16} /> {volver.etiqueta}
      </Link>
      <div className="flex flex-wrap items-center gap-3">
        <h1 className="text-[28px] font-semibold text-texto">{equipo?.codigo ?? 'Equipo'}</h1>
        {equipo ? <EtiquetaEstado estado={equipo.estado} /> : null}
      </div>
      {equipo ? (
        <p className="-mt-4 text-[14px] text-texto-secundario">
          {[equipo.tipo, equipo.marca, equipo.modelo].filter(Boolean).join(' · ')}
        </p>
      ) : null}
      <HistorialEquipo equipoId={id} rutaTicket={rutaTicket} />
    </div>
  );
}

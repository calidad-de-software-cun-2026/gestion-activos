// Tickets del empleado en la web. Capa: módulo empleado (RF-05, RF-10).
import { Link, useSearchParams } from 'react-router-dom';
import { MessageSquareWarning } from 'lucide-react';
import { usePerfil } from '../../shared/layout/usePerfil';
import { Pestanas } from '../../shared/ui/pestanas';
import { useTickets } from '../tickets/useTickets';
import { ListaTickets } from '../tickets/TarjetaTicket';

type Vista = 'en_curso' | 'cerrados';

/** Ruta /empleado/tickets. `?vista=cerrados` muestra los ya cerrados. */
export function EmpleadoTicketsPagina() {
  const perfil = usePerfil();
  const [params, setParams] = useSearchParams();
  const vista: Vista = params.get('vista') === 'cerrados' ? 'cerrados' : 'en_curso';
  const { data: tickets = [], isLoading, error } = useTickets();
  const mios = tickets.filter((t) => t.creado_por === perfil.id);
  const enCurso = mios.filter((t) => t.estado !== 'cerrado');
  const lista = vista === 'en_curso' ? enCurso : mios.filter((t) => t.estado === 'cerrado');

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-[28px] font-semibold text-texto">Mis tickets</h1>
          <p className="mt-1 text-[14px] text-texto-secundario">
            Tus reportes y en qué van. Se actualizan solos.
          </p>
        </div>
        <Link
          to="/empleado/reportar"
          className="inline-flex items-center gap-2 rounded-control border border-primario bg-primario px-4 py-2 text-[14px] font-medium text-white transition-colors hover:bg-primario-hover"
        >
          <MessageSquareWarning size={16} /> Reportar falla
        </Link>
      </div>
      <Pestanas
        etiqueta="Vista de tickets"
        valor={vista}
        onCambiar={(v) => setParams(v === 'cerrados' ? { vista: v } : {}, { replace: true })}
        opciones={[
          { valor: 'en_curso', etiqueta: 'En curso', contador: enCurso.length },
          { valor: 'cerrados', etiqueta: 'Cerrados' },
        ]}
      />
      <ListaTickets
        tickets={lista}
        cargando={isLoading}
        error={error}
        rutaDetalle={(t) => `/empleado/tickets/${t.id}`}
        vacio={
          vista === 'en_curso'
            ? {
                titulo: 'No tienes reportes en curso',
                descripcion: 'Si un equipo falla, usa “Reportar falla”.',
              }
            : { titulo: 'Aún no tienes tickets cerrados' }
        }
      />
    </div>
  );
}

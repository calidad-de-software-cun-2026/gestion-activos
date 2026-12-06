// Tickets del técnico en la web. Capa: módulo tecnico (RF-07).
import { Link, useSearchParams } from 'react-router-dom';
import { Wrench } from 'lucide-react';
import { usePerfil } from '../../shared/layout/usePerfil';
import { Pestanas } from '../../shared/ui/pestanas';
import { useTickets } from '../tickets/useTickets';
import { ListaTickets } from '../tickets/TarjetaTicket';
import { ticketsDelTecnico, type VistaTecnico } from './tecnico.reglas';

/** Ruta /tecnico/tickets. `?vista=resueltos` muestra los de los últimos 30 días. */
export function TecnicoTicketsPagina() {
  const perfil = usePerfil();
  const [params, setParams] = useSearchParams();
  const vista: VistaTecnico = params.get('vista') === 'resueltos' ? 'resueltos' : 'pendientes';
  const { data: tickets = [], isLoading, error } = useTickets();
  const pendientes = ticketsDelTecnico(tickets, perfil.id, 'pendientes');
  const lista = vista === 'pendientes' ? pendientes : ticketsDelTecnico(tickets, perfil.id, vista);

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-[28px] font-semibold text-texto">
            Hola, {perfil.nombre.split(' ')[0]}
          </h1>
          <p className="mt-1 text-[14px] text-texto-secundario">
            Estos son los tickets que te asignaron.
          </p>
        </div>
        <Link
          to="/tecnico/mantenimientos/nuevo"
          className="inline-flex items-center gap-2 rounded-control border border-primario bg-primario px-4 py-2 text-[14px] font-medium text-white transition-colors hover:bg-primario-hover"
        >
          <Wrench size={16} /> Registrar mantenimiento
        </Link>
      </div>
      <Pestanas
        etiqueta="Vista de tickets"
        valor={vista}
        onCambiar={(v) => setParams(v === 'resueltos' ? { vista: v } : {}, { replace: true })}
        opciones={[
          { valor: 'pendientes', etiqueta: 'Por atender', contador: pendientes.length },
          { valor: 'resueltos', etiqueta: 'Resueltos (30 días)' },
        ]}
      />
      <ListaTickets
        tickets={lista}
        cargando={isLoading}
        error={error}
        rutaDetalle={(t) => `/tecnico/tickets/${t.id}`}
        vacio={
          vista === 'pendientes'
            ? {
                titulo: 'No tienes tickets por atender',
                descripcion: 'Cuando el administrador te asigne uno, aparecerá aquí.',
              }
            : { titulo: 'No has resuelto tickets en los últimos 30 días' }
        }
      />
    </div>
  );
}

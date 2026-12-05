// Página de inicio del panel admin. Capa: módulo inicio (RF-05, RF-11).
import { Link, useSearchParams } from 'react-router-dom';
import { Card } from '../../shared/ui/card';
import { useTickets } from '../tickets/useTickets';
import type { Perfil } from '../auth/auth.api';
import { DashboardReportes } from '../reportes/DashboardReportes';
import { periodoDesdeUrl } from '../reportes/reportes.formato';

/** Página de inicio del panel administrador. */
export function InicioPagina({ perfil }: { perfil: Perfil }) {
  const { data: tickets = [] } = useTickets();
  const [params, setParams] = useSearchParams();
  const dias = periodoDesdeUrl(params.get('dias'));

  const sinAsignar = tickets.filter((t) => t.estado === 'abierto' && !t.tecnico_id).length;
  const enProceso = tickets.filter(
    (t) => t.estado === 'en_proceso' || t.estado === 'asignado',
  ).length;
  const resueltosPorCerrar = tickets.filter((t) => t.estado === 'resuelto').length;

  return (
    <div>
      <h1 className="text-[24px] font-semibold text-texto">Hola, {perfil.nombre}</h1>
      <p className="mt-2 text-[14px] text-texto-secundario">
        Resumen general del estado de activos y soporte técnico.
      </p>

      <div className="mt-8 grid gap-6 md:grid-cols-3">
        <Link to="/tickets?estado=abierto">
          <Card className="p-6 transition-shadow hover:shadow-sm">
            <div className="text-[14px] font-medium text-texto-secundario">Sin asignar</div>
            <div className="mt-2 text-[30px] font-semibold text-texto">{sinAsignar}</div>
          </Card>
        </Link>
        <Link to="/tickets?estado=en_atencion">
          <Card className="p-6 transition-shadow hover:shadow-sm">
            <div className="text-[14px] font-medium text-texto-secundario">En proceso</div>
            <div className="mt-2 text-[30px] font-semibold text-texto">{enProceso}</div>
          </Card>
        </Link>
        <Link to="/tickets?estado=resuelto">
          <Card className="p-6 transition-shadow hover:shadow-sm">
            <div className="text-[14px] font-medium text-texto-secundario">
              Resueltos por cerrar
            </div>
            <div className="mt-2 text-[30px] font-semibold text-texto">{resueltosPorCerrar}</div>
          </Card>
        </Link>
      </div>

      <DashboardReportes
        dias={dias}
        alCambiarDias={(d) => setParams({ dias: String(d) }, { replace: true })}
      />
    </div>
  );
}

// Página de inicio del panel admin. Capa: módulo inicio (RF-05, RF-11).
import { Link, useSearchParams } from 'react-router-dom';
import { CircleCheckBig, Clock3, Inbox } from 'lucide-react';
import { Card } from '../../shared/ui/card';
import { useResumenAdmin } from '../tickets/useTickets';
import type { Perfil } from '../auth/auth.api';
import { DashboardReportes } from '../reportes/DashboardReportes';
import { periodoDesdeUrl } from '../reportes/reportes.formato';

/** Página de inicio del panel administrador. */
export function InicioPagina({ perfil }: { perfil: Perfil }) {
  const { data: resumen, isLoading } = useResumenAdmin();
  const [params, setParams] = useSearchParams();
  const dias = periodoDesdeUrl(params.get('dias'));

  const kpis = [
    {
      titulo: 'Sin asignar',
      valor: resumen?.sinAsignar ?? 0,
      a: '/tickets?estado=abierto',
      icono: Inbox,
      tono: 'bg-ticket-abierto-fondo text-ticket-abierto-texto',
    },
    {
      titulo: 'En proceso',
      valor: resumen?.enProceso ?? 0,
      a: '/tickets?estado=en_atencion',
      icono: Clock3,
      tono: 'bg-ticket-asignado-fondo text-ticket-asignado-texto',
    },
    {
      titulo: 'Resueltos por cerrar',
      valor: resumen?.resueltosPorCerrar ?? 0,
      a: '/tickets?estado=resuelto',
      icono: CircleCheckBig,
      tono: 'bg-ticket-resuelto-fondo text-ticket-resuelto-texto',
    },
  ] as const;

  return (
    <div className="space-y-8">
      <div>
        <p className="text-[13px] font-medium text-texto-secundario">Panel de control</p>
        <h1 className="mt-1 text-[28px] font-semibold tracking-tight text-texto">
          Hola, {perfil.nombre.split(' ')[0]}
        </h1>
        <p className="mt-2 text-[14px] text-texto-secundario">
          Resumen general del estado de activos y soporte técnico.
        </p>
      </div>

      <div className="grid gap-4 md:grid-cols-3">
        {kpis.map((kpi, i) => {
          const Icono = kpi.icono;
          return (
            <Link key={kpi.titulo} to={kpi.a} className="group block">
              <Card
                className="entrar p-5 transition-all duration-200 hover:-translate-y-0.5 hover:shadow-[0_8px_24px_rgba(17,24,39,0.06)]"
                style={{ animationDelay: `${i * 70}ms` }}
              >
                <div className="flex items-start justify-between gap-4">
                  <div>
                    <p className="text-[13px] font-medium text-texto-secundario">{kpi.titulo}</p>
                    {isLoading ? (
                      <div className="mt-3 h-9 w-16 animate-pulse rounded-md bg-hover-fila" />
                    ) : (
                      <p className="mt-2 text-[32px] font-semibold tracking-tight text-texto tabular-nums">
                        {kpi.valor}
                      </p>
                    )}
                  </div>
                  <span
                    className={`grid h-10 w-10 shrink-0 place-items-center rounded-xl ${kpi.tono} transition-transform duration-200 group-hover:scale-105`}
                  >
                    <Icono size={20} strokeWidth={1.8} />
                  </span>
                </div>
              </Card>
            </Link>
          );
        })}
      </div>

      <DashboardReportes
        dias={dias}
        alCambiarDias={(d) => setParams({ dias: String(d) }, { replace: true })}
      />
    </div>
  );
}

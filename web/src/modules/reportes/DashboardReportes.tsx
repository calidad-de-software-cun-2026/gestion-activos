// Dashboard de métricas para el admin. Capa: módulo reportes (RF-11).
import { Link } from 'react-router-dom';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { Skeleton } from '../../shared/ui/skeleton';
import { TablaDatos, type Columna } from '../../shared/ui/tabla';
import { EstadoVacio } from '../../shared/ui/vacio';
import { Barras } from './Barras';
import type { EquipoConMasTickets } from './reportes.api';
import {
  PERIODOS,
  filasEquipos,
  filasMantenimientos,
  filasPrioridad,
  filasTickets,
  formatoHoras,
} from './reportes.formato';
import { useResumen } from './useResumen';

const COLUMNAS: Columna<EquipoConMasTickets>[] = [
  {
    clave: 'codigo',
    encabezado: 'Código',
    renderizar: (e) => (
      <Link to={`/equipos/${e.id}`} className="font-medium text-primario hover:underline">
        {e.codigo}
      </Link>
    ),
  },
  {
    clave: 'equipo',
    encabezado: 'Equipo',
    renderizar: (e) => [e.tipo, e.marca, e.modelo].filter(Boolean).join(' · '),
  },
  { clave: 'total', encabezado: 'Tickets', renderizar: (e) => e.total, alineacion: 'derecha' },
];

function Numero({
  titulo,
  valor,
  detalle,
}: {
  titulo: string;
  valor: string | number;
  detalle: string;
}) {
  return (
    <Card className="p-5">
      <p className="text-[13px] font-medium text-texto-secundario">{titulo}</p>
      <p className="mt-2 text-[30px] font-semibold tracking-tight text-texto tabular-nums">
        {valor}
      </p>
      <p className="mt-2 text-[12px] text-texto-secundario">{detalle}</p>
    </Card>
  );
}

/** Métricas del periodo elegido. Usada por InicioPagina; el periodo vive en la URL. */
export function DashboardReportes({
  dias,
  alCambiarDias,
}: {
  dias: number;
  alCambiarDias: (dias: number) => void;
}) {
  const { data, isLoading, error, refetch, isFetching } = useResumen(dias);

  return (
    <section aria-label="Reportes" className="space-y-5">
      <div className="flex flex-wrap items-end justify-between gap-4 border-t border-borde pt-8">
        <div>
          <h2 className="text-[18px] font-semibold tracking-tight text-texto">
            Reportes y métricas
          </h2>
          <p className="mt-1 text-[13px] text-texto-secundario">
            Movimiento de los últimos {dias} días.
          </p>
        </div>
        <div
          className="flex items-center gap-1 rounded-lg border border-borde bg-superficie p-1"
          role="group"
          aria-label="Periodo"
        >
          {PERIODOS.map((p) => (
            <button
              key={p}
              type="button"
              aria-pressed={p === dias}
              onClick={() => alCambiarDias(p)}
              className={`rounded-md px-3 py-1.5 text-[13px] font-medium transition-all duration-200 ${
                p === dias
                  ? 'bg-primario-suave text-primario shadow-[inset_0_0_0_1px_rgba(37,99,235,0.12)]'
                  : 'text-texto-secundario hover:bg-hover-fila hover:text-texto'
              }`}
            >
              {p} días
            </button>
          ))}
        </div>
      </div>

      {isLoading ? (
        <div className="space-y-4">
          <div className="grid gap-4 md:grid-cols-3">
            <Skeleton className="h-[112px]" />
            <Skeleton className="h-[112px]" />
            <Skeleton className="h-[112px]" />
          </div>
          <div className="grid gap-4 lg:grid-cols-2">
            <Skeleton className="h-[220px]" />
            <Skeleton className="h-[220px]" />
            <Skeleton className="h-[220px]" />
            <Skeleton className="h-[220px]" />
          </div>
          <Skeleton className="h-[180px]" />
        </div>
      ) : error || !data ? (
        <Card className="p-6">
          <p className="text-[14px] text-error">
            {error instanceof Error ? error.message : 'No se pudieron cargar los reportes'}
          </p>
          <Button
            variante="secundario"
            className="mt-4"
            onClick={() => refetch()}
            disabled={isFetching}
          >
            Reintentar
          </Button>
        </Card>
      ) : (
        <div
          key={dias}
          className={`space-y-4 transition-opacity duration-200 ${isFetching ? 'opacity-60' : 'opacity-100'}`}
        >
          <div className="grid gap-4 md:grid-cols-3">
            <div className="entrar" style={{ animationDelay: '0ms' }}>
              <Numero
                titulo="Tickets creados"
                valor={data.creados_en_periodo}
                detalle={`En los últimos ${dias} días`}
              />
            </div>
            <div className="entrar" style={{ animationDelay: '60ms' }}>
              <Numero
                titulo="Tickets cerrados"
                valor={data.cerrados_en_periodo}
                detalle={`En los últimos ${dias} días`}
              />
            </div>
            <div className="entrar" style={{ animationDelay: '120ms' }}>
              <Numero
                titulo="Tiempo promedio de cierre"
                valor={formatoHoras(data.horas_promedio_cierre)}
                detalle="Desde creación hasta cierre"
              />
            </div>
          </div>
          <div className="grid gap-4 lg:grid-cols-2">
            <div className="entrar" style={{ animationDelay: '80ms' }}>
              <Barras titulo="Tickets por estado" filas={filasTickets(data.tickets_por_estado)} />
            </div>
            <div className="entrar" style={{ animationDelay: '140ms' }}>
              <Barras titulo="Equipos por estado" filas={filasEquipos(data.equipos_por_estado)} />
            </div>
            <div className="entrar" style={{ animationDelay: '200ms' }}>
              <Barras
                titulo="Pendientes por prioridad"
                filas={filasPrioridad(data.pendientes_por_prioridad)}
              />
            </div>
            <div className="entrar" style={{ animationDelay: '260ms' }}>
              <Barras
                titulo="Mantenimientos del periodo"
                filas={filasMantenimientos(data.mantenimientos_en_periodo)}
              />
            </div>
          </div>
          <div className="entrar" style={{ animationDelay: '320ms' }}>
            <Card className="p-6">
              <div className="mb-4">
                <h2 className="text-[16px] font-semibold text-texto">Equipos con más fallas</h2>
                <p className="mt-1 text-[13px] text-texto-secundario">
                  Equipos con más tickets reportados en el periodo.
                </p>
              </div>
              <TablaDatos
                columnas={COLUMNAS}
                filas={data.equipos_con_mas_tickets}
                claveFila={(e) => e.id}
                estadoVacio={
                  <EstadoVacio
                    titulo="Sin fallas en el periodo"
                    descripcion="Ningún equipo tuvo tickets en estos días."
                  />
                }
              />
            </Card>
          </div>
        </div>
      )}
    </section>
  );
}

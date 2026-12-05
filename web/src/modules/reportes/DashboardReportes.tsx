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

function Numero({ titulo, valor }: { titulo: string; valor: string | number }) {
  return (
    <Card className="p-6">
      <div className="text-[14px] font-medium text-texto-secundario">{titulo}</div>
      <div className="mt-2 text-[30px] font-semibold text-texto">{valor}</div>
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
    <section className="mt-10" aria-label="Reportes">
      <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
        <h2 className="text-[18px] font-semibold text-texto">Reportes</h2>
        <div className="flex gap-1 rounded-control border border-borde p-1" role="group">
          {PERIODOS.map((p) => (
            <button
              key={p}
              type="button"
              aria-pressed={p === dias}
              onClick={() => alCambiarDias(p)}
              className={`rounded px-3 py-1 text-[13px] font-medium ${
                p === dias ? 'bg-primario text-white' : 'text-texto-secundario hover:text-texto'
              }`}
            >
              {p} días
            </button>
          ))}
        </div>
      </div>

      {isLoading ? (
        <div className="grid gap-6 md:grid-cols-3">
          <Skeleton className="h-28" />
          <Skeleton className="h-28" />
          <Skeleton className="h-28" />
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
        <div className="space-y-6">
          <div className="grid gap-6 md:grid-cols-3">
            <Numero titulo="Tickets creados en el periodo" valor={data.creados_en_periodo} />
            <Numero titulo="Tickets cerrados en el periodo" valor={data.cerrados_en_periodo} />
            <Numero
              titulo="Horas promedio hasta el cierre"
              valor={formatoHoras(data.horas_promedio_cierre)}
            />
          </div>
          <div className="grid gap-6 lg:grid-cols-2">
            <Barras titulo="Tickets por estado" filas={filasTickets(data.tickets_por_estado)} />
            <Barras titulo="Equipos por estado" filas={filasEquipos(data.equipos_por_estado)} />
            <Barras
              titulo="Pendientes por prioridad"
              filas={filasPrioridad(data.pendientes_por_prioridad)}
            />
            <Barras
              titulo="Mantenimientos del periodo"
              filas={filasMantenimientos(data.mantenimientos_en_periodo)}
            />
          </div>
          <Card className="p-6">
            <h2 className="mb-4 text-[16px] font-semibold text-texto">Equipos con más fallas</h2>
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
      )}
    </section>
  );
}

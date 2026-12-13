// Pantalla de lista de tickets admin. Capa: módulo tickets/presentación (RF-05).
import { useMemo, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { Input } from '../../shared/ui/input';
import { Select } from '../../shared/ui/select';
import { Skeleton } from '../../shared/ui/skeleton';
import { EtiquetaEstado, IndicadorPrioridad } from '../../shared/ui/badge';
import { EstadoVacio } from '../../shared/ui/vacio';
import { TablaDatos } from '../../shared/ui/tabla';
import { useTickets } from './useTickets';
import type { Ticket } from './tickets.api';

const PRIORIDAD_VALOR: Record<string, number> = { alta: 3, media: 2, baja: 1 };

function formatearFechaRelativa(iso: string) {
  const diff = Date.now() - new Date(iso).getTime();
  const horas = Math.floor(diff / (1000 * 60 * 60));
  if (horas < 1) return 'hace un momento';
  if (horas < 24) return `hace ${horas} h`;
  const dias = Math.floor(horas / 24);
  return `hace ${dias} d`;
}

/** Página de gestión de tickets. Usada por ruta /tickets (RF-05). */
export function TicketsPagina() {
  const [pagina, setPagina] = useState(1);
  const { data: todos = [], isLoading, error } = useTickets();
  const porPagina = 20;

  const [busqueda, setBusqueda] = useState('');
  // El filtro de estado vive en la URL (?estado=) para que Inicio enlace a la lista filtrada.
  const [searchParams, setSearchParams] = useSearchParams();
  const filtroEstado = searchParams.get('estado') ?? 'pendientes';
  const setFiltroEstado = (valor: string) =>
    setSearchParams(valor === 'pendientes' ? {} : { estado: valor }, { replace: true });
  const [filtroPrioridad, setFiltroPrioridad] = useState('todos');

  const ticketsFiltrados = useMemo(() => {
    const q = busqueda.trim().toLowerCase();
    const lista = (todos ?? []).filter((t) => {
      const estadoOk =
        filtroEstado === 'todos' ||
        (filtroEstado === 'pendientes' &&
          ['abierto', 'asignado', 'en_proceso', 'resuelto'].includes(t.estado)) ||
        (filtroEstado === 'en_atencion' && ['asignado', 'en_proceso'].includes(t.estado)) ||
        t.estado === filtroEstado;
      const prioridadOk = filtroPrioridad === 'todos' || t.prioridad === filtroPrioridad;
      const qOk =
        !q ||
        (t.equipo?.codigo ?? '').toLowerCase().includes(q) ||
        t.descripcion.toLowerCase().includes(q);
      return estadoOk && prioridadOk && qOk;
    });

    return lista.sort((a, b) => {
      const pA = PRIORIDAD_VALOR[a.prioridad] ?? 0;
      const pB = PRIORIDAD_VALOR[b.prioridad] ?? 0;
      if (pA !== pB) return pB - pA;
      return new Date(a.creado_en).getTime() - new Date(b.creado_en).getTime();
    });
  }, [todos, busqueda, filtroEstado, filtroPrioridad]);

  const total = ticketsFiltrados.length;
  const paginas = Math.max(1, Math.ceil(total / porPagina));
  // La página se ajusta si los filtros dejan menos resultados.
  const paginaActual = Math.min(pagina, paginas);
  const tickets = ticketsFiltrados.slice((paginaActual - 1) * porPagina, paginaActual * porPagina);

  /** Cambiar un filtro vuelve a la primera página. */
  const cambiarFiltro = (aplicar: () => void) => {
    aplicar();
    setPagina(1);
  };

  const columnas = [
    {
      clave: 'equipo',
      encabezado: 'Equipo',
      renderizar: (t: Ticket) => (
        <Link className="font-medium text-texto hover:text-primario" to={`/tickets/${t.id}`}>
          {t.equipo?.codigo ?? '—'}
        </Link>
      ),
    },
    {
      clave: 'descripcion',
      encabezado: 'Descripción',
      renderizar: (t: Ticket) => (
        <span className="block max-w-[320px] truncate text-texto-secundario" title={t.descripcion}>
          {t.descripcion}
        </span>
      ),
    },
    {
      clave: 'prioridad',
      encabezado: 'Prioridad',
      renderizar: (t: Ticket) => <IndicadorPrioridad prioridad={t.prioridad} />,
    },
    {
      clave: 'estado',
      encabezado: 'Estado',
      renderizar: (t: Ticket) => <EtiquetaEstado tipo="ticket" estado={t.estado} />,
    },
    {
      clave: 'reporto',
      encabezado: 'Reportó',
      renderizar: (t: Ticket) => (
        <span className="text-texto-secundario">{t.creador?.nombre ?? '—'}</span>
      ),
    },
    {
      clave: 'tecnico',
      encabezado: 'Técnico',
      renderizar: (t: Ticket) => (
        <span className="text-texto-secundario">{t.tecnico?.nombre ?? 'Sin asignar'}</span>
      ),
    },
    {
      clave: 'creado',
      encabezado: 'Creado',
      renderizar: (t: Ticket) => (
        <span className="text-texto-secundario">{formatearFechaRelativa(t.creado_en)}</span>
      ),
    },
  ];

  return (
    <div>
      <div className="mb-6 flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-semibold text-texto">Tickets</h1>
          <p className="text-[14px] text-texto-secundario">
            Help desk y seguimiento de fallas de equipos.
          </p>
        </div>
      </div>

      <Card className="p-4">
        <div className="mb-4 flex flex-wrap gap-3">
          <div className="min-w-[220px] flex-1">
            <Input
              placeholder="Buscar por código o descripción"
              value={busqueda}
              onChange={(e) => cambiarFiltro(() => setBusqueda(e.target.value))}
            />
          </div>
          <div className="w-[180px]">
            <Select
              value={filtroEstado}
              onChange={(e) => cambiarFiltro(() => setFiltroEstado(e.target.value))}
            >
              <option value="pendientes">Pendientes</option>
              <option value="todos">Todos los estados</option>
              <option value="en_atencion">En atención</option>
              <option value="abierto">Abierto</option>
              <option value="asignado">Asignado</option>
              <option value="en_proceso">En proceso</option>
              <option value="resuelto">Resuelto</option>
              <option value="cerrado">Cerrado</option>
            </Select>
          </div>
          <div className="w-[160px]">
            <Select
              value={filtroPrioridad}
              onChange={(e) => cambiarFiltro(() => setFiltroPrioridad(e.target.value))}
            >
              <option value="todos">Todas prioridades</option>
              <option value="alta">Alta</option>
              <option value="media">Media</option>
              <option value="baja">Baja</option>
            </Select>
          </div>
        </div>

        {isLoading ? (
          <div className="space-y-2">
            {[...Array(5)].map((_, i) => (
              <Skeleton key={i} className="h-12 w-full" />
            ))}
          </div>
        ) : error ? (
          <p className="text-[14px] text-error">
            {error instanceof Error ? error.message : 'Error al cargar'}
          </p>
        ) : (
          <TablaDatos
            columnas={columnas}
            filas={tickets}
            claveFila={(t) => t.id}
            estadoVacio={
              <EstadoVacio
                titulo="No hay tickets"
                descripcion="No se encontraron tickets con los filtros actuales."
              />
            }
          />
        )}

        {paginas > 1 && (
          <div className="mt-4 flex items-center justify-between border-t border-borde pt-4">
            <p className="text-[14px] text-texto-secundario">
              Página {paginaActual} de {paginas} ({total} tickets en total)
            </p>
            <div className="flex gap-2">
              <Button
                variante="secundario"
                disabled={paginaActual === 1 || isLoading}
                onClick={() => setPagina(paginaActual - 1)}
              >
                Anterior
              </Button>
              <Button
                variante="secundario"
                disabled={paginaActual === paginas || isLoading}
                onClick={() => setPagina(paginaActual + 1)}
              >
                Siguiente
              </Button>
            </div>
          </div>
        )}
      </Card>
    </div>
  );
}

// Pantalla de lista de tickets admin. Capa: módulo tickets/presentación (RF-05).
import { useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { CircleCheck, CircleX, Eye, Undo2, UserPlus, WandSparkles } from 'lucide-react';
import { Card } from '../../shared/ui/card';
import { Input } from '../../shared/ui/input';
import { Select } from '../../shared/ui/select';
import { Skeleton } from '../../shared/ui/skeleton';
import { EtiquetaEstado, IndicadorPrioridad } from '../../shared/ui/badge';
import { EstadoVacio } from '../../shared/ui/vacio';
import { Paginacion } from '../../shared/ui/paginacion';
import { TablaDatos, type Columna } from '../../shared/ui/tabla';
import { MenuAcciones, type AccionMenu } from '../../shared/ui/menuAcciones';
import { accionesAdmin } from './tickets.reglas';
import { useAccionesTicket } from './useAccionesTicket';
import { useTicketsPagina } from './useTickets';
import type { Ticket } from './tickets.api';

const POR_PAGINA = 20;
const ICONO_ACCION = {
  asignar: UserPlus,
  reasignar: UserPlus,
  devolver: Undo2,
  cerrar: CircleCheck,
  descartar: CircleX,
};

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
  const [busqueda, setBusqueda] = useState('');
  const [busquedaAplicada, setBusquedaAplicada] = useState('');

  // El filtro de estado vive en la URL (?estado=) para que Inicio enlace a la lista filtrada.
  const [searchParams, setSearchParams] = useSearchParams();
  const filtroEstado = searchParams.get('estado') ?? 'pendientes';
  const setFiltroEstado = (valor: string) =>
    setSearchParams(valor === 'pendientes' ? {} : { estado: valor }, { replace: true });
  const [filtroPrioridad, setFiltroPrioridad] = useState('todos');

  // Esperamos a que el usuario deje de escribir para no consultar en cada tecla.
  useEffect(() => {
    const texto = busqueda.trim();
    if (texto === busquedaAplicada) return;
    const temporizador = setTimeout(() => {
      setBusquedaAplicada(texto);
      setPagina(1);
    }, 350);
    return () => clearTimeout(temporizador);
  }, [busqueda, busquedaAplicada]);

  const { data, isLoading, isFetching, isPlaceholderData, error, dataUpdatedAt } = useTicketsPagina(
    pagina,
    POR_PAGINA,
    { estado: filtroEstado, prioridad: filtroPrioridad, busqueda: busquedaAplicada },
  );

  const tickets = data?.tickets ?? [];
  const total = data?.total ?? 0;
  const totalPaginas = Math.max(1, Math.ceil(total / POR_PAGINA));
  const paginaActual = Math.min(pagina, totalPaginas);

  // Si los datos en tiempo real reducen el total, volvemos a una página válida.
  useEffect(() => {
    if (pagina > totalPaginas) {
      // eslint-disable-next-line react-hooks/set-state-in-effect -- ajuste defensivo de la página
      setPagina(totalPaginas);
    }
  }, [pagina, totalPaginas]);

  /** Cambiar un filtro vuelve a la primera página. */
  const cambiarFiltro = (aplicar: () => void) => {
    aplicar();
    setPagina(1);
  };

  // La tabla se vuelve a montar cuando llegan los datos de la página nueva:
  // así reproducimos la entrada suave una sola vez, sobre los datos definitivos.
  const claveTabla = `${paginaActual}-${isPlaceholderData ? 'cargando' : dataUpdatedAt}`;
  const animarEntrada = !isPlaceholderData;

  const { ejecutar, asignarAutomatico, dialogos } = useAccionesTicket();
  const accionesDe = (t: Ticket): AccionMenu[] => [
    { etiqueta: 'Ver detalle', icono: Eye, to: `/tickets/${t.id}` },
    ...(t.estado === 'abierto' && !t.tecnico_id
      ? [
          {
            etiqueta: 'Asignar automáticamente',
            icono: WandSparkles,
            onElegir: () => void asignarAutomatico(t),
          },
        ]
      : []),
    ...accionesAdmin(t.estado).map((accion) => ({
      etiqueta: accion.etiqueta,
      icono: ICONO_ACCION[accion.clave as keyof typeof ICONO_ACCION],
      peligro: accion.peligro,
      onElegir: () => ejecutar(t, accion),
    })),
  ];

  const columnas: Columna<Ticket>[] = [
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
        <span
          className="block max-w-[200px] truncate xl:max-w-[320px] text-texto-secundario"
          title={t.descripcion}
        >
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
    {
      clave: 'acciones',
      encabezado: 'Acciones',
      alineacion: 'derecha',
      fija: true,
      renderizar: (t: Ticket) => (
        <MenuAcciones
          nombre={`el ticket de ${t.equipo?.codigo ?? 'equipo'}`}
          acciones={accionesDe(t)}
        />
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
              onChange={(e) => setBusqueda(e.target.value)}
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
          <div
            key={claveTabla}
            className={`transition-opacity duration-300 ${
              isFetching ? 'opacity-50' : 'opacity-100'
            } ${animarEntrada ? 'entrar-pagina' : ''}`}
          >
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
          </div>
        )}

        {!isLoading && !error && (
          <div className="mt-4 flex flex-col gap-3 border-t border-borde pt-4 sm:flex-row sm:items-center sm:justify-between">
            <p
              aria-live="polite"
              className="flex items-center gap-2 text-[14px] text-texto-secundario"
            >
              {isFetching && (
                <span
                  className="h-3.5 w-3.5 animate-spin rounded-full border-2 border-borde border-t-primario"
                  aria-hidden
                />
              )}
              Página {paginaActual} de {totalPaginas} ({total} {total === 1 ? 'ticket' : 'tickets'})
            </p>
            {totalPaginas > 1 && (
              <Paginacion
                pagina={paginaActual}
                totalPaginas={totalPaginas}
                onCambiar={setPagina}
                cargando={isFetching}
              />
            )}
          </div>
        )}
      </Card>
      {dialogos}
    </div>
  );
}

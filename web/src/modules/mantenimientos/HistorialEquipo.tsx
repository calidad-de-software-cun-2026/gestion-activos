// Componente de historial de equipo. Capa: módulo mantenimientos (RF-09, RF-10).
import { useState } from 'react';
import { Link } from 'react-router-dom';
import { Pencil, Trash2 } from 'lucide-react';
import { Card } from '../../shared/ui/card';
import { Badge, EtiquetaEstado } from '../../shared/ui/badge';
import { MenuAcciones } from '../../shared/ui/menuAcciones';
import { BotonConfirmar } from '../../shared/ui/confirmar';
import { Skeleton } from '../../shared/ui/skeleton';
import { EstadoVacio } from '../../shared/ui/vacio';
import { useToast } from '../../shared/ui/toast';
import { useHistorialEquipo, useEliminarMantenimiento } from './useMantenimientos';
import { fechaHistorial } from './mantenimientos.reglas';

interface HistorialEquipoProps {
  equipoId: string;
  esAdmin?: boolean;
  onEditarMantenimiento?: (refId: string) => void;
  /** A dónde lleva tocar un ticket; null = no se abre (el técnico no abre tickets ajenos). */
  rutaTicket?: ((ticketId: string) => string) | null;
}

export function HistorialEquipo({
  equipoId,
  esAdmin,
  onEditarMantenimiento,
  rutaTicket = (id) => `/tickets/${id}`,
}: HistorialEquipoProps) {
  const { data: historial = [], isLoading, error } = useHistorialEquipo(equipoId);
  const eliminarMantenimientoMut = useEliminarMantenimiento(equipoId);
  const toast = useToast();

  const [filtro, setFiltro] = useState<'todo' | 'mantenimientos' | 'tickets'>('todo');
  const [mantenimientoAEliminar, setMantenimientoAEliminar] = useState<string | null>(null);

  if (isLoading) return <Skeleton className="h-48 w-full" />;
  if (error)
    return (
      <p className="text-[14px] text-error">
        {error instanceof Error ? error.message : 'Error al cargar el historial'}
      </p>
    );

  const eventosFiltrados = historial.filter((ev) => {
    if (filtro === 'mantenimientos') return ev.origen === 'mantenimiento';
    if (filtro === 'tickets') return ev.origen === 'ticket';
    return true;
  });

  const confirmarEliminar = async () => {
    if (!mantenimientoAEliminar) return;
    try {
      await eliminarMantenimientoMut.mutateAsync(mantenimientoAEliminar);
      setMantenimientoAEliminar(null);
      toast.notificarExito('Mantenimiento eliminado');
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'No se pudo eliminar el mantenimiento');
    }
  };

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <h2 className="text-[18px] font-semibold text-texto">Historial del equipo</h2>
        <div className="flex gap-1 rounded-md bg-fondo p-1 border border-borde text-[13px]">
          <button
            type="button"
            className={`rounded px-3 py-1 font-medium transition-colors ${
              filtro === 'todo'
                ? 'bg-primario text-white'
                : 'text-texto-secundario hover:text-texto'
            }`}
            onClick={() => setFiltro('todo')}
          >
            Todo
          </button>
          <button
            type="button"
            className={`rounded px-3 py-1 font-medium transition-colors ${
              filtro === 'mantenimientos'
                ? 'bg-primario text-white'
                : 'text-texto-secundario hover:text-texto'
            }`}
            onClick={() => setFiltro('mantenimientos')}
          >
            Mantenimientos
          </button>
          <button
            type="button"
            className={`rounded px-3 py-1 font-medium transition-colors ${
              filtro === 'tickets'
                ? 'bg-primario text-white'
                : 'text-texto-secundario hover:text-texto'
            }`}
            onClick={() => setFiltro('tickets')}
          >
            Tickets
          </button>
        </div>
      </div>

      {eventosFiltrados.length === 0 ? (
        <EstadoVacio
          titulo="Sin registros"
          descripcion="Este equipo no tiene registros para el filtro elegido."
        />
      ) : (
        <div className="space-y-3">
          {eventosFiltrados.map((ev, idx) => {
            const fechaFormateada = fechaHistorial(ev.fecha, ev.origen);

            const contenidoCard = (
              <Card className="p-4 transition-shadow hover:shadow-sm">
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div className="flex items-center gap-2">
                    {ev.origen === 'mantenimiento' ? (
                      <Badge tono={ev.tipo === 'preventivo' ? 'exito' : 'neutral'}>
                        {ev.tipo === 'preventivo' ? 'Preventivo' : 'Correctivo'}
                      </Badge>
                    ) : (
                      <EtiquetaEstado tipo="ticket" estado={ev.tipo} />
                    )}
                    <span className="text-[12px] text-texto-secundario">{fechaFormateada}</span>
                  </div>
                  <div className="flex items-center gap-1 text-[13px] text-texto-secundario">
                    <span>
                      Responsable:{' '}
                      <span className="font-medium text-texto">
                        {ev.responsable || 'Sin técnico'}
                      </span>
                    </span>
                    {esAdmin && ev.origen === 'mantenimiento' ? (
                      <div className="-my-2 -mr-2">
                        <MenuAcciones
                          nombre={`el mantenimiento del ${fechaFormateada}`}
                          acciones={[
                            {
                              etiqueta: 'Editar',
                              icono: Pencil,
                              onElegir: () => onEditarMantenimiento?.(ev.referencia),
                            },
                            {
                              etiqueta: 'Eliminar',
                              icono: Trash2,
                              peligro: true,
                              onElegir: () => setMantenimientoAEliminar(ev.referencia),
                            },
                          ]}
                        />
                      </div>
                    ) : null}
                  </div>
                </div>

                <h3 className="mt-2 text-[15px] font-semibold text-texto">{ev.titulo}</h3>
                {ev.detalle ? (
                  <p className="mt-1 line-clamp-2 text-[14px] text-texto-secundario">
                    {ev.detalle}
                  </p>
                ) : null}
              </Card>
            );

            return ev.origen === 'ticket' && rutaTicket ? (
              <Link
                key={`${ev.origen}-${ev.referencia}-${idx}`}
                to={rutaTicket(ev.referencia)}
                className="block"
              >
                {contenidoCard}
              </Link>
            ) : (
              <div key={`${ev.origen}-${ev.referencia}-${idx}`}>{contenidoCard}</div>
            );
          })}
        </div>
      )}

      <BotonConfirmar
        abierto={!!mantenimientoAEliminar}
        titulo="Eliminar mantenimiento"
        mensaje="¿Está seguro de eliminar este registro de mantenimiento?"
        onCerrar={() => setMantenimientoAEliminar(null)}
        onConfirmar={confirmarEliminar}
        cargando={eliminarMantenimientoMut.isPending}
      />
    </div>
  );
}

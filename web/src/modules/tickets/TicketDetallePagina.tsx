// Pantalla de detalle de ticket admin. Capa: módulo tickets/presentación (RF-05).
import { useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { Card } from '../../shared/ui/card';
import { Button } from '../../shared/ui/button';
import { Select } from '../../shared/ui/select';
import { BotonConfirmar } from '../../shared/ui/confirmar';
import { EtiquetaEstado, IndicadorPrioridad } from '../../shared/ui/badge';
import { Skeleton } from '../../shared/ui/skeleton';
import { useToast } from '../../shared/ui/toast';
import { accionesAdmin, type AccionAdmin } from './tickets.reglas';
import {
  useActualizarEstadoAdmin,
  useActualizarPrioridad,
  useAsignarAutomatico,
  useTicket,
} from './useTickets';
import { DialogoAsignar } from './DialogoAsignar';
import { TicketFotos } from './TicketFotos';
import { TicketSeguimiento } from './TicketSeguimiento';
import type { PrioridadTicket } from './tickets.api';

/** Página de detalle de ticket. Usada por ruta /tickets/:id. */
export function TicketDetallePagina() {
  const { id = '' } = useParams();
  const { data: ticket, isLoading, error } = useTicket(id);
  const prioridadMut = useActualizarPrioridad();
  const estadoMut = useActualizarEstadoAdmin();
  const asignarAutoMut = useAsignarAutomatico();
  const toast = useToast();

  const [dialogoAsignar, setDialogoAsignar] = useState(false);
  const [modalConfirm, setModalConfirm] = useState<null | {
    accion: AccionAdmin;
    titulo: string;
    mensaje: string;
  }>(null);

  if (isLoading)
    return (
      <div className="space-y-3">
        <Skeleton className="h-8 w-64" />
        <Skeleton className="h-64 w-full" />
      </div>
    );
  if (error || !ticket)
    return (
      <p className="text-[14px] text-error">
        {error instanceof Error ? error.message : 'Ticket no encontrado'}
      </p>
    );

  const acciones = accionesAdmin(ticket.estado);

  const ejecutarAccionAdmin = async (accion: AccionAdmin) => {
    if (accion.clave === 'asignar' || accion.clave === 'reasignar') {
      setDialogoAsignar(true);
      return;
    }
    if (accion.clave === 'descartar') {
      setModalConfirm({
        accion,
        titulo: 'Descartar ticket',
        mensaje: 'El ticket se cerrará sin atender.',
      });
      return;
    }
    if (accion.clave === 'cerrar') {
      setModalConfirm({ accion, titulo: 'Cerrar ticket', mensaje: '¿Cerrar este ticket?' });
      return;
    }
    if (accion.clave === 'devolver') {
      setModalConfirm({
        accion,
        titulo: 'Devolver al técnico',
        mensaje: '¿Devolver el ticket al técnico asignado?',
      });
      return;
    }
  };

  const confirmarModal = async () => {
    if (!modalConfirm) return;
    try {
      const cl = modalConfirm.accion.clave;
      if (cl === 'descartar' || cl === 'cerrar') {
        await estadoMut.mutateAsync({ ticketId: ticket.id, estado: 'cerrado' });
        toast.notificarExito('Ticket cerrado');
      } else if (cl === 'devolver') {
        await estadoMut.mutateAsync({ ticketId: ticket.id, estado: 'en_proceso' });
        toast.notificarExito('Ticket devuelto al técnico');
      }
      setModalConfirm(null);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al actualizar');
    }
  };

  return (
    <div>
      <div className="mb-6 flex flex-wrap items-center justify-between gap-4">
        <div>
          <Link to="/tickets" className="text-[14px] text-texto-secundario hover:text-texto">
            ← Volver a tickets
          </Link>
          <div className="mt-1 flex items-center gap-3">
            <h1 className="text-[24px] font-semibold text-texto">
              Ticket #{ticket.id.slice(0, 8)}
            </h1>
            <EtiquetaEstado tipo="ticket" estado={ticket.estado} />
            <IndicadorPrioridad prioridad={ticket.prioridad} />
          </div>
        </div>

        <div className="flex gap-2">
          {ticket.estado === 'abierto' && !ticket.tecnico_id ? (
            <Button
              variante="secundario"
              disabled={asignarAutoMut.isPending}
              onClick={async () => {
                try {
                  const res = await asignarAutoMut.mutateAsync(ticket.id);
                  toast.notificarExito(`Asignado a ${res.tecnico_nombre}`);
                } catch (e) {
                  toast.notificarError(
                    e instanceof Error ? e.message : 'Error al asignar automáticamente',
                  );
                }
              }}
            >
              {asignarAutoMut.isPending ? 'Asignando...' : 'Asignar automáticamente'}
            </Button>
          ) : null}
          {acciones.map((acc) => (
            <Button
              key={acc.clave}
              variante={acc.peligro ? 'peligro' : 'secundario'}
              onClick={() => ejecutarAccionAdmin(acc)}
            >
              {acc.etiqueta}
            </Button>
          ))}
        </div>
      </div>

      <div className="grid gap-6 lg:grid-cols-[1fr_360px]">
        <div className="space-y-6">
          <Card className="p-6">
            <h2 className="mb-4 text-[16px] font-semibold text-texto">Detalles del reporte</h2>
            <div className="grid grid-cols-2 gap-4 text-[14px]">
              <div>
                <span className="text-texto-secundario">Equipo</span>
                <p className="mt-1 font-medium text-texto">
                  <Link className="hover:text-primario" to={`/equipos/${ticket.equipo_id}`}>
                    {ticket.equipo?.codigo ?? 'Ver equipo'} ({ticket.equipo?.tipo})
                  </Link>
                </p>
              </div>
              <div>
                <span className="text-texto-secundario">Reportó</span>
                <p className="mt-1 font-medium text-texto">{ticket.creador?.nombre ?? '—'}</p>
              </div>
              <div>
                <span className="text-texto-secundario">Técnico asignado</span>
                <p className="mt-1 font-medium text-texto">
                  {ticket.tecnico?.nombre ?? 'Sin asignar'}
                </p>
              </div>
              <div>
                <span className="text-texto-secundario">Fecha de creación</span>
                <p className="mt-1 font-medium text-texto">
                  {new Date(ticket.creado_en).toLocaleString()}
                </p>
              </div>
            </div>

            <div className="mt-6 border-t border-borde pt-4">
              <span className="text-[14px] text-texto-secundario">Descripción de la falla</span>
              <p className="mt-1 text-[14px] text-texto">{ticket.descripcion}</p>
            </div>
          </Card>

          <Card className="p-6">
            <h2 className="mb-4 text-[16px] font-semibold text-texto">Atención del técnico</h2>
            {ticket.estado === 'resuelto' || ticket.estado === 'cerrado' || ticket.diagnostico ? (
              <div className="space-y-4 text-[14px]">
                <div>
                  <span className="text-texto-secundario">Diagnóstico</span>
                  <p className="mt-1 text-texto">{ticket.diagnostico || '—'}</p>
                </div>
                <div>
                  <span className="text-texto-secundario">Solución</span>
                  <p className="mt-1 text-texto">{ticket.solucion || '—'}</p>
                </div>
                {ticket.fecha_atencion ? (
                  <div>
                    <span className="text-texto-secundario">Fecha de atención</span>
                    <p className="mt-1 text-texto">{ticket.fecha_atencion}</p>
                  </div>
                ) : null}
              </div>
            ) : (
              <p className="text-[14px] text-texto-secundario">
                El técnico aún no ha completado el diagnóstico y solución.
              </p>
            )}

            <TicketFotos ticketId={ticket.id} />
          </Card>

          <TicketSeguimiento ticketId={ticket.id} />
        </div>

        <div className="space-y-6">
          <Card className="p-6">
            <h2 className="mb-4 text-[16px] font-semibold text-texto">Configuración</h2>
            <div className="space-y-4">
              <div>
                <label className="mb-1 block text-[14px] font-medium text-texto">Prioridad</label>
                <Select
                  value={ticket.prioridad}
                  disabled={ticket.estado === 'cerrado'}
                  onChange={async (e) => {
                    try {
                      await prioridadMut.mutateAsync({
                        ticketId: ticket.id,
                        prioridad: e.target.value as PrioridadTicket,
                      });
                      toast.notificarExito('Prioridad actualizada');
                    } catch (err) {
                      toast.notificarError(err instanceof Error ? err.message : 'Error');
                    }
                  }}
                >
                  <option value="baja">Baja</option>
                  <option value="media">Media</option>
                  <option value="alta">Alta</option>
                </Select>
              </div>
            </div>
          </Card>
        </div>
      </div>

      <DialogoAsignar
        ticketId={ticket.id}
        tecnicoActualId={ticket.tecnico_id}
        abierto={dialogoAsignar}
        onCerrar={() => setDialogoAsignar(false)}
      />

      <BotonConfirmar
        abierto={!!modalConfirm}
        titulo={modalConfirm?.titulo ?? ''}
        mensaje={modalConfirm?.mensaje ?? ''}
        onCerrar={() => setModalConfirm(null)}
        onConfirmar={confirmarModal}
        cargando={estadoMut.isPending}
      />
    </div>
  );
}

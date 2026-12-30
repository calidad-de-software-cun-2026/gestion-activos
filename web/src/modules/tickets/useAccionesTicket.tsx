// Acciones del admin sobre un ticket, con sus diálogos. Capa: módulo tickets (RF-05, RF-06).
// La comparten la lista y el detalle para que ambas hagan exactamente lo mismo.
import { useState } from 'react';
import { BotonConfirmar } from '../../shared/ui/confirmar';
import { useToast } from '../../shared/ui/toast';
import { DialogoAsignar } from './DialogoAsignar';
import type { AccionAdmin } from './tickets.reglas';
import type { Ticket } from './tickets.api';
import { useActualizarEstadoAdmin, useAsignarAutomatico } from './useTickets';

const CONFIRMACIONES: Record<string, { titulo: string; mensaje: string }> = {
  descartar: { titulo: 'Descartar ticket', mensaje: 'El ticket se cerrará sin atender.' },
  cerrar: { titulo: 'Cerrar ticket', mensaje: '¿Cerrar este ticket?' },
  devolver: {
    titulo: 'Devolver al técnico',
    mensaje: '¿Devolver el ticket al técnico asignado?',
  },
};

/** Devuelve cómo iniciar cada acción y los diálogos que la página debe pintar. */
export function useAccionesTicket() {
  const estadoMut = useActualizarEstadoAdmin();
  const asignarAutoMut = useAsignarAutomatico();
  const toast = useToast();
  const [asignando, setAsignando] = useState<Ticket | null>(null);
  const [confirmando, setConfirmando] = useState<{ ticket: Ticket; clave: string } | null>(null);

  const ejecutar = (ticket: Ticket, accion: AccionAdmin) => {
    if (accion.clave === 'asignar' || accion.clave === 'reasignar') setAsignando(ticket);
    else if (accion.clave in CONFIRMACIONES) setConfirmando({ ticket, clave: accion.clave });
  };

  const asignarAutomatico = async (ticket: Ticket) => {
    try {
      const res = await asignarAutoMut.mutateAsync(ticket.id);
      toast.notificarExito(`Asignado a ${res.tecnico_nombre}`);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al asignar automáticamente');
    }
  };

  const confirmar = async () => {
    if (!confirmando) return;
    const devolver = confirmando.clave === 'devolver';
    try {
      await estadoMut.mutateAsync({
        ticketId: confirmando.ticket.id,
        estado: devolver ? 'en_proceso' : 'cerrado',
      });
      toast.notificarExito(devolver ? 'Ticket devuelto al técnico' : 'Ticket cerrado');
      setConfirmando(null);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al actualizar');
    }
  };

  const dialogos = (
    <>
      {asignando ? (
        <DialogoAsignar
          ticketId={asignando.id}
          tecnicoActualId={asignando.tecnico_id}
          abierto
          onCerrar={() => setAsignando(null)}
        />
      ) : null}
      <BotonConfirmar
        abierto={!!confirmando}
        titulo={confirmando ? CONFIRMACIONES[confirmando.clave].titulo : ''}
        mensaje={confirmando ? CONFIRMACIONES[confirmando.clave].mensaje : ''}
        onCerrar={() => setConfirmando(null)}
        onConfirmar={confirmar}
        cargando={estadoMut.isPending}
      />
    </>
  );

  return { ejecutar, asignarAutomatico, asignandoAuto: asignarAutoMut.isPending, dialogos };
}

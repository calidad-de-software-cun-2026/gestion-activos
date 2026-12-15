// Formulario de atención del técnico. Capa: módulo tecnico (RF-07).
import { useState } from 'react';
import { Card } from '../../shared/ui/card';
import { Button } from '../../shared/ui/button';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import { Textarea } from '../../shared/ui/textarea';
import { BotonConfirmar } from '../../shared/ui/confirmar';
import { useToast } from '../../shared/ui/toast';
import { fechaLocalHoy } from '../mantenimientos/mantenimientos.reglas';
import type { Ticket } from '../tickets/tickets.api';
import { puedeResolver, siguienteEstadoTecnico } from './tecnico.reglas';
import { useAtenderTicket } from './useTecnico';

/** Se monta con `key={ticket.id}`: el estado inicial sale del ticket. */
export function AtencionTicket({ ticket }: { ticket: Ticket }) {
  const toast = useToast();
  const atender = useAtenderTicket();
  const [diagnostico, setDiagnostico] = useState(ticket.diagnostico ?? '');
  const [solucion, setSolucion] = useState(ticket.solucion ?? '');
  const [fecha, setFecha] = useState(ticket.fecha_atencion?.slice(0, 10) ?? '');
  const [conSeguimiento, setConSeguimiento] = useState(!!ticket.fecha_seguimiento);
  const [fechaSeguimiento, setFechaSeguimiento] = useState(ticket.fecha_seguimiento?.slice(0, 10) ?? '');
  const [confirmar, setConfirmar] = useState(false);

  const siguiente = siguienteEstadoTecnico(ticket.estado);
  const editable = siguiente !== null;
  const esAsignado = ticket.estado === 'asignado';
  const completo = puedeResolver(diagnostico, solucion);
  // Este formulario solo se muestra en En Proceso: el seguimiento es opcional
  // y solo existe mientras el ticket está en ese estado (0018).
  const datos = {
    diagnostico: diagnostico.trim(),
    solucion: solucion.trim(),
    fecha_atencion: fecha || null,
    fecha_seguimiento: conSeguimiento ? (fechaSeguimiento || null) : null,
  };

  const ejecutar = async (accion: Parameters<typeof atender.mutateAsync>[0], exito: string) => {
    try {
      await atender.mutateAsync(accion);
      toast.notificarExito(exito);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'No se pudo guardar');
    }
  };

  if (!editable) {
    return (
      <Card className="p-6">
        <h2 className="text-[16px] font-semibold text-texto">Atención</h2>
        <dl className="mt-4 grid gap-4 sm:grid-cols-2">
          <div>
            <dt className="text-[12px] font-medium text-texto-secundario">Diagnóstico</dt>
            <dd className="mt-1 whitespace-pre-line text-[14px]">{ticket.diagnostico ?? '—'}</dd>
          </div>
          <div>
            <dt className="text-[12px] font-medium text-texto-secundario">Solución</dt>
            <dd className="mt-1 whitespace-pre-line text-[14px]">{ticket.solucion ?? '—'}</dd>
          </div>
        </dl>
        <p className="mt-4 text-[13px] text-texto-secundario">
          {ticket.estado === 'resuelto'
            ? 'Esperando la revisión del administrador.'
            : 'El ticket está cerrado.'}
        </p>
      </Card>
    );
  }

  // Mientras el ticket está Asignado no se escriben diagnóstico ni solución:
  // el técnico primero inicia la atención y recién ahí aparece el formulario.
  if (esAsignado) {
    return (
      <Card className="p-6">
        <h2 className="text-[16px] font-semibold text-texto">Atención</h2>
        <p className="mt-2 text-[14px] text-texto-secundario">
          El ticket está asignado. Inicia la atención para registrar el diagnóstico y la solución.
        </p>
        <div className="mt-4">
          <Button
            disabled={atender.isPending}
            onClick={() =>
              ejecutar({ ticketId: ticket.id, estado: 'en_proceso' }, 'Atención iniciada')
            }
          >
            {atender.isPending ? 'Iniciando...' : 'Empezar atención'}
          </Button>
        </div>
      </Card>
    );
  }

  return (
    <Card className="p-6">
      <h2 className="text-[16px] font-semibold text-texto">Atención</h2>
      <div className="mt-4 space-y-4">
        <div>
          <Label htmlFor="diagnostico">Diagnóstico</Label>
          <Textarea
            id="diagnostico"
            rows={3}
            maxLength={1000}
            placeholder="¿Qué tiene el equipo?"
            value={diagnostico}
            onChange={(e) => setDiagnostico(e.target.value)}
          />
        </div>
        <div>
          <Label htmlFor="solucion">Solución</Label>
          <Textarea
            id="solucion"
            rows={3}
            maxLength={1000}
            placeholder="¿Qué hiciste para arreglarlo?"
            value={solucion}
            onChange={(e) => setSolucion(e.target.value)}
          />
        </div>
        <div className="max-w-[220px]">
          <Label htmlFor="fecha-atencion">Fecha de atención</Label>
          <Input
            id="fecha-atencion"
            type="date"
            max={fechaLocalHoy()}
            value={fecha}
            onChange={(e) => setFecha(e.target.value)}
          />
        </div>

        <div className="flex flex-col gap-3 rounded-control border border-borde p-4">
          <div className="flex items-center gap-2">
            <input
              id="con-seguimiento"
              type="checkbox"
              className="h-4 w-4 rounded border-borde text-primario focus:ring-primario"
              checked={conSeguimiento}
              onChange={(e) => setConSeguimiento(e.target.checked)}
            />
            <Label htmlFor="con-seguimiento" className="mb-0 cursor-pointer font-medium">
              Requiere seguimiento posterior
            </Label>
          </div>

          {conSeguimiento && (
            <div className="ml-6 max-w-[220px] animate-in fade-in slide-in-from-top-1 duration-200">
              <Label htmlFor="fecha-seguimiento">Próximo seguimiento</Label>
              <Input
                id="fecha-seguimiento"
                type="date"
                min={fechaLocalHoy()}
                value={fechaSeguimiento}
                onChange={(e) => setFechaSeguimiento(e.target.value)}
              />
              <p className="mt-1 text-[12px] text-texto-secundario">
                El ticket se mantendrá En Proceso hasta esta fecha.
              </p>
            </div>
          )}
        </div>
      </div>
      <div className="mt-6 flex flex-wrap gap-2">
        <Button
          variante="secundario"
          disabled={atender.isPending}
          onClick={() => ejecutar({ ticketId: ticket.id, datos }, 'Atención guardada')}
        >
          Guardar
        </Button>
        <Button
          disabled={atender.isPending || !completo || conSeguimiento}
          onClick={() => setConfirmar(true)}
        >
          Marcar resuelto
        </Button>
      </div>
      {conSeguimiento ? (
        <p className="mt-2 text-[12px] text-error">
          No puedes resolver un ticket que tiene seguimiento pendiente. Desactiva el seguimiento primero.
        </p>
      ) : !completo ? (
        <p className="mt-2 text-[12px] text-texto-secundario">
          Escribe el diagnóstico y la solución para resolver.
        </p>
      ) : null}
      <BotonConfirmar
        abierto={confirmar}
        peligro={false}
        titulo="Marcar resuelto"
        mensaje="El administrador revisará la solución y cerrará el ticket. Después ya no podrás editarlo."
        cargando={atender.isPending}
        onCerrar={() => setConfirmar(false)}
        onConfirmar={async () => {
          setConfirmar(false);
          // Se guarda la atención y se cambia el estado juntos: la BD exige ambos al resolver.
          await ejecutar({ ticketId: ticket.id, datos, estado: 'resuelto' }, 'Ticket resuelto');
        }}
      />
    </Card>
  );
}

// Diálogo para asignar o reasignar el técnico de un ticket. Capa: módulo tickets (RF-06).
import { useState } from 'react';
import { Button } from '../../shared/ui/button';
import { Dialogo } from '../../shared/ui/dialogo';
import { Select } from '../../shared/ui/select';
import { useToast } from '../../shared/ui/toast';
import { useAsignarTicket, useCargaTecnicos } from './useTickets';

/** Lista técnicos activos con su carga actual. Usada por TicketDetallePagina. */
export function DialogoAsignar({
  ticketId,
  tecnicoActualId,
  abierto,
  onCerrar,
}: {
  ticketId: string;
  tecnicoActualId: string | null;
  abierto: boolean;
  onCerrar: () => void;
}) {
  const cargaTecnicos = useCargaTecnicos();
  const asignarMut = useAsignarTicket();
  const toast = useToast();
  const [tecnicoSel, setTecnicoSel] = useState('');

  const cerrar = () => {
    setTecnicoSel('');
    onCerrar();
  };

  const guardar = async () => {
    if (!tecnicoSel) return;
    try {
      await asignarMut.mutateAsync({ ticketId, tecnicoId: tecnicoSel });
      toast.notificarExito('Técnico asignado correctamente');
      cerrar();
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al asignar');
    }
  };

  const tecnicos = (cargaTecnicos.data ?? []).filter((t) => t.id !== tecnicoActualId);

  return (
    <Dialogo abierto={abierto} titulo="Asignar técnico" onCerrar={cerrar}>
      <div className="space-y-4">
        <div>
          <label
            htmlFor="tecnico-asignar"
            className="mb-1 block text-[14px] font-medium text-texto"
          >
            Técnico activo
          </label>
          <Select
            id="tecnico-asignar"
            value={tecnicoSel}
            onChange={(e) => setTecnicoSel(e.target.value)}
          >
            <option value="">Selecciona un técnico</option>
            {tecnicos.map((tec) => (
              <option key={tec.id} value={tec.id}>
                {tec.nombre} · {tec.activos} activos
              </option>
            ))}
          </Select>
        </div>
        <div className="flex justify-end gap-2 pt-2">
          <Button variante="secundario" onClick={cerrar}>
            Cancelar
          </Button>
          <Button onClick={guardar} disabled={!tecnicoSel || asignarMut.isPending}>
            Asignar
          </Button>
        </div>
      </div>
    </Dialogo>
  );
}

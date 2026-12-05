// Asignación de un equipo a un empleado. Capa: módulo equipos/presentación (RF-03).
import { useState } from 'react';
import { Button } from '../../shared/ui/button';
import { Dialogo } from '../../shared/ui/dialogo';
import { Label } from '../../shared/ui/label';
import { Select } from '../../shared/ui/select';
import { useToast } from '../../shared/ui/toast';
import { useActualizarEquipo, useEmpleadosActivos } from './useEquipos';
import type { Equipo } from './equipos.api';

/** Elige un empleado activo para el equipo. Usada por EquiposPagina. */
export function DialogoAsignarEquipo({
  equipo,
  onCerrar,
}: {
  equipo: Equipo | null;
  onCerrar: () => void;
}) {
  const empleados = useEmpleadosActivos();
  const actualizar = useActualizarEquipo();
  const toast = useToast();
  const [asignadoA, setAsignadoA] = useState('');

  const cerrar = () => {
    setAsignadoA('');
    onCerrar();
  };

  const guardar = async () => {
    if (!equipo || !asignadoA) return;
    try {
      await actualizar.mutateAsync({
        id: equipo.id,
        datos: { asignado_a: asignadoA, estado: 'asignado' },
      });
      toast.notificarExito('Equipo asignado');
      cerrar();
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al asignar');
    }
  };

  return (
    <Dialogo abierto={!!equipo} titulo="Asignar equipo" onCerrar={cerrar}>
      {equipo ? (
        <div className="space-y-4">
          <p className="text-[14px] text-texto-secundario">
            Asignar <span className="font-medium text-texto">{equipo.codigo}</span> a un empleado
            activo.
          </p>
          <div>
            <Label htmlFor="e-asignado">Empleado</Label>
            <Select
              id="e-asignado"
              value={asignadoA}
              onChange={(e) => setAsignadoA(e.target.value)}
            >
              <option value="">Selecciona un empleado</option>
              {(empleados.data ?? []).map((em) => (
                <option key={em.id} value={em.id}>
                  {em.nombre}
                </option>
              ))}
            </Select>
          </div>
          <div className="flex justify-end gap-2">
            <Button variante="secundario" onClick={cerrar}>
              Cancelar
            </Button>
            <Button onClick={guardar} disabled={!asignadoA || actualizar.isPending}>
              Asignar
            </Button>
          </div>
        </div>
      ) : null}
    </Dialogo>
  );
}

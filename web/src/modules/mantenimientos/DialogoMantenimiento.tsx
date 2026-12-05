// Diálogo de mantenimiento. Capa: módulo mantenimientos (RF-09).
import { useState } from 'react';
import { Dialogo } from '../../shared/ui/dialogo';
import { Button } from '../../shared/ui/button';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import { Select } from '../../shared/ui/select';
import { useToast } from '../../shared/ui/toast';
import {
  useTecnicosActivos,
  useRegistrarMantenimiento,
  useEditarMantenimiento,
} from './useMantenimientos';
import type { Mantenimiento, TipoMantenimiento } from './mantenimientos.api';
import { fechaLocalHoy, validarMantenimiento } from './mantenimientos.reglas';

interface DialogoMantenimientoProps {
  abierto: boolean;
  onCerrar: () => void;
  equipoId: string;
  mantenimiento?: Mantenimiento | null;
}

export function DialogoMantenimiento({
  abierto,
  onCerrar,
  equipoId,
  mantenimiento,
}: DialogoMantenimientoProps) {
  const { data: tecnicos = [] } = useTecnicosActivos();
  const registrarMut = useRegistrarMantenimiento();
  const editarMut = useEditarMantenimiento(equipoId);
  const toast = useToast();

  const hoyStr = fechaLocalHoy();

  // El diálogo se monta con `key` (como DialogoUsuario): el estado inicial sale de las props.
  const [tecnicoId, setTecnicoId] = useState(mantenimiento?.tecnico_id ?? '');
  const [tipo, setTipo] = useState<TipoMantenimiento>(mantenimiento?.tipo ?? 'preventivo');
  const [fecha, setFecha] = useState(mantenimiento?.fecha ?? hoyStr);
  const [observaciones, setObservaciones] = useState(mantenimiento?.observaciones ?? '');
  const [errorLocal, setErrorLocal] = useState('');

  const guardar = async (e: React.FormEvent) => {
    e.preventDefault();
    setErrorLocal('');

    const error = validarMantenimiento({ tecnicoId, fecha, observaciones, hoy: hoyStr });
    if (error) {
      setErrorLocal(error);
      return;
    }

    try {
      const obsTrim = observaciones.trim() || null;
      if (mantenimiento) {
        await editarMut.mutateAsync({
          id: mantenimiento.id,
          datos: { tecnico_id: tecnicoId, tipo, fecha, observaciones: obsTrim },
        });
        toast.notificarExito('Mantenimiento actualizado');
      } else {
        await registrarMut.mutateAsync({
          equipo_id: equipoId,
          tecnico_id: tecnicoId,
          tipo,
          fecha,
          observaciones: obsTrim,
        });
        toast.notificarExito('Mantenimiento registrado');
      }
      onCerrar();
    } catch (err) {
      setErrorLocal(err instanceof Error ? err.message : 'Error al guardar');
    }
  };

  const cargando = registrarMut.isPending || editarMut.isPending;

  return (
    <Dialogo
      abierto={abierto}
      titulo={mantenimiento ? 'Editar mantenimiento' : 'Registrar mantenimiento'}
      onCerrar={onCerrar}
    >
      <form onSubmit={guardar} className="space-y-4">
        {errorLocal ? <p className="text-[14px] text-error">{errorLocal}</p> : null}

        <div>
          <Label>Técnico responsable *</Label>
          <Select value={tecnicoId} onChange={(e) => setTecnicoId(e.target.value)} required>
            <option value="">Seleccione un técnico...</option>
            {tecnicos.map((t) => (
              <option key={t.id} value={t.id}>
                {t.nombre}
              </option>
            ))}
          </Select>
        </div>

        <div>
          <Label>Tipo de mantenimiento *</Label>
          <Select
            value={tipo}
            onChange={(e) => setTipo(e.target.value as TipoMantenimiento)}
            required
          >
            <option value="preventivo">Preventivo</option>
            <option value="correctivo">Correctivo</option>
          </Select>
        </div>

        <div>
          <Label>Fecha *</Label>
          <Input
            type="date"
            value={fecha}
            max={hoyStr}
            onChange={(e) => setFecha(e.target.value)}
            required
          />
        </div>

        <div>
          <Label>Observaciones (opcional)</Label>
          <textarea
            className="w-full rounded-md border border-borde bg-fondo p-2 text-[14px] text-texto outline-none focus:border-primario"
            rows={3}
            maxLength={1000}
            value={observaciones}
            onChange={(e) => setObservaciones(e.target.value)}
            placeholder="Detalles del mantenimiento..."
          />
          <div className="text-right text-[12px] text-texto-secundario">
            {observaciones.length}/1000
          </div>
        </div>

        <div className="flex justify-end gap-2 pt-2">
          <Button type="button" variante="secundario" onClick={onCerrar}>
            Cancelar
          </Button>
          <Button type="submit" disabled={cargando}>
            {cargando ? 'Guardando...' : 'Guardar'}
          </Button>
        </div>
      </form>
    </Dialogo>
  );
}

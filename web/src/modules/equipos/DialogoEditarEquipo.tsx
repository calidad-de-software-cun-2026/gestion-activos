// Formulario para editar los datos de un equipo. Capa: módulo equipos/presentación.
import { useState } from 'react';
import { z } from 'zod';
import { Button } from '../../shared/ui/button';
import { Dialogo } from '../../shared/ui/dialogo';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import { Select } from '../../shared/ui/select';
import { Textarea } from '../../shared/ui/textarea';
import { useToast } from '../../shared/ui/toast';
import { TIPOS_EQUIPO } from './equipos.constantes';
import { useActualizarEquipo } from './useEquipos';
import type { Equipo } from './equipos.api';

const esquema = z.object({
  tipo: z.string().trim().min(1, 'Tipo requerido'),
  marca: z.string().optional(),
  modelo: z.string().optional(),
  serial: z.string().optional(),
  ubicacion: z.string().optional(),
  observaciones: z.string().optional(),
});

/** Edita tipo, marca, modelo, serial, ubicación y observaciones. El código no cambia. */
export function DialogoEditarEquipo({
  equipo,
  onCerrar,
}: {
  equipo: Equipo | null;
  onCerrar: () => void;
}) {
  const actualizar = useActualizarEquipo();
  const toast = useToast();
  const [errores, setErrores] = useState<Record<string, string>>({});
  const [form, setForm] = useState({
    tipo: TIPOS_EQUIPO.includes(equipo?.tipo ?? '') ? (equipo?.tipo ?? '') : 'Otro',
    tipoOtro: TIPOS_EQUIPO.includes(equipo?.tipo ?? '') ? '' : (equipo?.tipo ?? ''),
    marca: equipo?.marca ?? '',
    modelo: equipo?.modelo ?? '',
    serial: equipo?.serial ?? '',
    ubicacion: equipo?.ubicacion ?? '',
    observaciones: equipo?.observaciones ?? '',
  });

  if (!equipo) return null;

  const cerrar = () => {
    setErrores({});
    onCerrar();
  };

  const guardar = async () => {
    const datosParaValidar = {
      ...form,
      tipo: form.tipo === 'Otro' ? form.tipoOtro : form.tipo,
    };
    const parsed = esquema.safeParse(datosParaValidar);
    if (!parsed.success) {
      const errs: Record<string, string> = {};
      parsed.error.issues.forEach((i) => {
        errs[String(i.path[0])] = i.message;
      });
      setErrores(errs);
      return;
    }
    try {
      await actualizar.mutateAsync({ id: equipo.id, datos: parsed.data });
      toast.notificarExito(`Equipo ${equipo.codigo} actualizado`);
      cerrar();
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al actualizar el equipo');
    }
  };

  const campo = (clave: 'marca' | 'modelo' | 'serial' | 'ubicacion', etiqueta: string) => (
    <div>
      <Label htmlFor={`ed-${clave}`}>{etiqueta}</Label>
      <Input
        id={`ed-${clave}`}
        value={form[clave]}
        onChange={(e) => setForm({ ...form, [clave]: e.target.value })}
      />
    </div>
  );

  return (
    <Dialogo abierto titulo={`Editar ${equipo.codigo}`} onCerrar={cerrar}>
      <div className="space-y-4">
        <div className="grid grid-cols-2 gap-3">
          <div>
            <Label htmlFor="ed-tipo">Tipo de equipo</Label>
            <Select
              id="ed-tipo"
              value={form.tipo}
              onChange={(e) => setForm({ ...form, tipo: e.target.value })}
            >
              {TIPOS_EQUIPO.map((t) => (
                <option key={t} value={t}>
                  {t}
                </option>
              ))}
            </Select>
          </div>
          {!TIPOS_EQUIPO.includes(form.tipo) && (
            <div>
              <Label htmlFor="ed-tipo-otro">¿Cuál tipo?</Label>
              <Input
                id="ed-tipo-otro"
                placeholder="Ej: Servidor"
                value={form.tipoOtro}
                onChange={(e) => setForm({ ...form, tipoOtro: e.target.value })}
              />
            </div>
          )}
        </div>
        <div className="grid grid-cols-2 gap-3">
          {campo('marca', 'Marca')}
          {campo('modelo', 'Modelo')}
        </div>
        <div className="grid grid-cols-2 gap-3">
          {campo('serial', 'Serial')}
          {campo('ubicacion', 'Ubicación')}
        </div>
        <div>
          <Label htmlFor="ed-observaciones">Observaciones (detalles o daños)</Label>
          <Textarea
            id="ed-observaciones"
            rows={3}
            value={form.observaciones}
            onChange={(e) => setForm({ ...form, observaciones: e.target.value })}
          />
        </div>
        <p className="text-[12px] text-texto-secundario">
          El código {equipo.codigo} no cambia: ya está impreso en el QR.
        </p>
        {Object.keys(errores).length > 0 ? (
          <p role="alert" className="text-[12px] text-error">
            {Object.values(errores).join(' ')}
          </p>
        ) : null}
        <div className="flex justify-end gap-2 pt-2">
          <Button variante="secundario" onClick={cerrar}>
            Cancelar
          </Button>
          <Button onClick={guardar} disabled={actualizar.isPending}>
            Guardar cambios
          </Button>
        </div>
      </div>
    </Dialogo>
  );
}

// Formulario de alta de equipo. Capa: módulo equipos/presentación (RF-03).
import { useState } from 'react';
import { z } from 'zod';
import { Button } from '../../shared/ui/button';
import { Dialogo } from '../../shared/ui/dialogo';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import { useToast } from '../../shared/ui/toast';
import { TIPOS_EQUIPO } from './equipos.constantes';
import { useCrearEquipo } from './useEquipos';
import type { Equipo } from './equipos.api';

const crearSchema = z.object({
  tipo: z.string().trim().min(1, 'Tipo requerido'),
  marca: z.string().optional(),
  modelo: z.string().optional(),
  serial: z.string().optional(),
  ubicacion: z.string().optional(),
});
const FORM_VACIO = { tipo: 'Portátil', marca: '', modelo: '', serial: '', ubicacion: '' };

/** Crea un equipo y avisa al padre para mostrar su QR. Usada por EquiposPagina. */
export function DialogoNuevoEquipo({
  abierto,
  onCerrar,
  onCreado,
}: {
  abierto: boolean;
  onCerrar: () => void;
  onCreado: (equipo: Equipo) => void;
}) {
  const crear = useCrearEquipo();
  const toast = useToast();
  const [form, setForm] = useState(FORM_VACIO);
  const [errores, setErrores] = useState<Record<string, string>>({});

  const cerrar = () => {
    setForm(FORM_VACIO);
    setErrores({});
    onCerrar();
  };

  const guardar = async () => {
    const parsed = crearSchema.safeParse(form);
    if (!parsed.success) {
      const errs: Record<string, string> = {};
      parsed.error.issues.forEach((i) => {
        errs[String(i.path[0])] = i.message;
      });
      setErrores(errs);
      return;
    }
    try {
      const equipo = await crear.mutateAsync(parsed.data);
      toast.notificarExito(`Equipo ${equipo.codigo} creado`);
      cerrar();
      onCreado(equipo);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al crear equipo');
    }
  };

  const campo = (clave: 'marca' | 'modelo' | 'serial' | 'ubicacion', etiqueta: string) => (
    <div>
      <Label htmlFor={`e-${clave}`}>{etiqueta}</Label>
      <Input
        id={`e-${clave}`}
        value={form[clave]}
        onChange={(e) => setForm({ ...form, [clave]: e.target.value })}
      />
    </div>
  );

  return (
    <Dialogo abierto={abierto} titulo="Nuevo equipo" onCerrar={cerrar}>
      <div className="space-y-4">
        <div>
          <Label htmlFor="e-tipo">Tipo</Label>
          <Input
            id="e-tipo"
            list="tipos-equipo"
            value={form.tipo}
            onChange={(e) => setForm({ ...form, tipo: e.target.value })}
          />
          <datalist id="tipos-equipo">
            {TIPOS_EQUIPO.map((t) => (
              <option key={t} value={t} />
            ))}
          </datalist>
          {errores.tipo ? <p className="mt-1 text-[12px] text-error">{errores.tipo}</p> : null}
        </div>
        <div className="grid grid-cols-2 gap-3">
          {campo('marca', 'Marca')}
          {campo('modelo', 'Modelo')}
        </div>
        <div className="grid grid-cols-2 gap-3">
          {campo('serial', 'Serial')}
          {campo('ubicacion', 'Ubicación')}
        </div>
        <p className="text-[12px] text-texto-secundario">
          El código se genera automáticamente al guardar.
        </p>
        <div className="flex justify-end gap-2">
          <Button variante="secundario" onClick={cerrar}>
            Cancelar
          </Button>
          <Button onClick={guardar} disabled={crear.isPending}>
            Guardar
          </Button>
        </div>
      </div>
    </Dialogo>
  );
}

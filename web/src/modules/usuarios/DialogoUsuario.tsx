// Formulario para crear o editar un usuario. Capa: módulo usuarios/presentación (RF-02).
import { useState } from 'react';
import { z } from 'zod';
import { Button } from '../../shared/ui/button';
import { Dialogo } from '../../shared/ui/dialogo';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import { Select } from '../../shared/ui/select';
import { useToast } from '../../shared/ui/toast';
import {
  MAX_CONTRASENA,
  MIN_CONTRASENA,
  NOMBRE_ROL,
  ROLES,
  generarContrasena,
} from './usuarios.constantes';
import { useActualizarUsuario, useCrearUsuario } from './useUsuarios';
import type { Rol, Usuario } from './usuarios.api';

const crearSchema = z.object({
  nombre: z.string().trim().min(1, 'Nombre requerido'),
  correo: z.string().trim().email('Correo inválido'),
  rol: z.enum(['admin', 'tecnico', 'empleado']),
  contrasena: z
    .string()
    .min(MIN_CONTRASENA, `La contraseña debe tener al menos ${MIN_CONTRASENA} caracteres`)
    .max(MAX_CONTRASENA, `La contraseña no puede pasar de ${MAX_CONTRASENA} caracteres`),
});
const editarSchema = crearSchema.pick({ nombre: true, rol: true });

type Modo = { tipo: 'crear' } | { tipo: 'editar'; usuario: Usuario };

/** Se monta con key distinta por usuario para reiniciar el formulario. Usada por UsuariosPagina. */
export function DialogoUsuario({
  modo,
  miId,
  onCerrar,
}: {
  modo: Modo;
  miId: string | undefined;
  onCerrar: () => void;
}) {
  const crear = useCrearUsuario();
  const actualizar = useActualizarUsuario();
  const toast = useToast();
  const editando = modo.tipo === 'editar' ? modo.usuario : null;
  const [form, setForm] = useState(() => ({
    nombre: editando?.nombre ?? '',
    correo: editando?.correo ?? '',
    rol: (editando?.rol ?? 'empleado') as Rol,
    contrasena: editando ? '' : generarContrasena(),
  }));
  const [errores, setErrores] = useState<Record<string, string>>({});
  const soyYo = !!editando && editando.id === miId;

  const guardar = async () => {
    const parsed = editando
      ? editarSchema.safeParse({ nombre: form.nombre, rol: form.rol })
      : crearSchema.safeParse(form);
    if (!parsed.success) {
      const errs: Record<string, string> = {};
      parsed.error.issues.forEach((i) => {
        errs[String(i.path[0])] = i.message;
      });
      setErrores(errs);
      return;
    }
    try {
      if (editando) {
        await actualizar.mutateAsync({ id: editando.id, datos: parsed.data });
        toast.notificarExito('Usuario actualizado');
      } else {
        await crear.mutateAsync(parsed.data as z.infer<typeof crearSchema>);
        toast.notificarExito('Usuario creado');
      }
      onCerrar();
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al guardar el usuario');
    }
  };

  const error = (clave: string) =>
    errores[clave] ? <p className="mt-1 text-[12px] text-error">{errores[clave]}</p> : null;

  return (
    <Dialogo abierto titulo={editando ? 'Editar usuario' : 'Nuevo usuario'} onCerrar={onCerrar}>
      <div className="space-y-4">
        <div>
          <Label htmlFor="u-nombre">Nombre</Label>
          <Input
            id="u-nombre"
            value={form.nombre}
            onChange={(e) => setForm({ ...form, nombre: e.target.value })}
          />
          {error('nombre')}
        </div>
        {!editando ? (
          <div>
            <Label htmlFor="u-correo">Correo</Label>
            <Input
              id="u-correo"
              type="email"
              value={form.correo}
              onChange={(e) => setForm({ ...form, correo: e.target.value })}
            />
            {error('correo')}
          </div>
        ) : null}
        <div>
          <Label htmlFor="u-rol">Rol</Label>
          <Select
            id="u-rol"
            value={form.rol}
            onChange={(e) => setForm({ ...form, rol: e.target.value as Rol })}
            disabled={soyYo}
          >
            {ROLES.map((r) => (
              <option key={r} value={r}>
                {NOMBRE_ROL[r]}
              </option>
            ))}
          </Select>
          {soyYo ? (
            <p className="mt-1 text-[12px] text-texto-secundario">
              No puedes cambiar tu propio rol.
            </p>
          ) : null}
        </div>
        {!editando ? (
          <div>
            <Label htmlFor="u-pass">Contraseña temporal</Label>
            <div className="flex gap-2">
              <Input
                id="u-pass"
                value={form.contrasena}
                onChange={(e) => setForm({ ...form, contrasena: e.target.value })}
              />
              <Button
                variante="secundario"
                type="button"
                onClick={() => setForm({ ...form, contrasena: generarContrasena() })}
              >
                Generar
              </Button>
            </div>
            {error('contrasena')}
          </div>
        ) : null}
        <div className="flex justify-end gap-2 pt-2">
          <Button variante="secundario" onClick={onCerrar}>
            Cancelar
          </Button>
          <Button onClick={guardar} disabled={crear.isPending || actualizar.isPending}>
            Guardar
          </Button>
        </div>
      </div>
    </Dialogo>
  );
}

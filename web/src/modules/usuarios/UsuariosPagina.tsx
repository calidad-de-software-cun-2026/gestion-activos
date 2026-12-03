// Pantalla de usuarios admin. Capa: módulo usuarios/presentación (RF-02).
import { useMemo, useState } from 'react';
import { z } from 'zod';
import { useSesion } from '../auth/useSesion';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { Dialogo } from '../../shared/ui/dialogo';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import { Select } from '../../shared/ui/select';
import { Skeleton } from '../../shared/ui/skeleton';
import { Badge } from '../../shared/ui/badge';
import { useToast } from '../../shared/ui/toast';
import { EstadoVacio } from '../../shared/ui/vacio';
import {
  useActivarUsuario,
  useActualizarUsuario,
  useCrearUsuario,
  useDesactivarUsuario,
  useUsuarios,
} from './useUsuarios';
import type { Rol, Usuario } from './usuarios.api';

const ROLES: Rol[] = ['admin', 'tecnico', 'empleado'];
const NOMBRE_ROL: Record<Rol, string> = {
  admin: 'Administrador',
  tecnico: 'Técnico',
  empleado: 'Empleado',
};
const crearSchema = z.object({
  nombre: z.string().trim().min(1, 'Nombre requerido'),
  correo: z.string().trim().email('Correo inválido'),
  rol: z.enum(['admin', 'tecnico', 'empleado']),
  contrasena: z.string().min(8, 'La contraseña debe tener al menos 8 caracteres'),
});

function generarContrasena() {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#$%';
  let out = '';
  const arr = crypto.getRandomValues(new Uint32Array(12));
  for (let i = 0; i < 12; i++) out += chars[arr[i] % chars.length];
  return out;
}

/** Página CRUD de usuarios. Usada por ruta /usuarios (RF-02). */
export function UsuariosPagina() {
  const sesion = useSesion();
  const miId = sesion.perfil?.id;
  const { data, isLoading, error } = useUsuarios();
  const crear = useCrearUsuario();
  const actualizar = useActualizarUsuario();
  const desactivar = useDesactivarUsuario();
  const activar = useActivarUsuario();
  const toast = useToast();

  const [busqueda, setBusqueda] = useState('');
  const [filtroRol, setFiltroRol] = useState<string>('todos');
  const [dialogo, setDialogo] = useState<
    | null
    | { tipo: 'crear' }
    | { tipo: 'editar'; usuario: Usuario }
    | { tipo: 'confirmar'; usuario: Usuario; accion: 'desactivar' | 'activar' }
  >(null);
  const [form, setForm] = useState({
    nombre: '',
    correo: '',
    rol: 'empleado' as Rol,
    contrasena: '',
  });
  const [erroresForm, setErroresForm] = useState<Record<string, string>>({});

  const usuarios = useMemo(() => {
    const q = busqueda.trim().toLowerCase();
    return (data ?? []).filter((u) => {
      const rolOk = filtroRol === 'todos' || u.rol === filtroRol;
      const qOk = !q || u.nombre.toLowerCase().includes(q) || u.correo.toLowerCase().includes(q);
      return rolOk && qOk;
    });
  }, [data, busqueda, filtroRol]);

  const abrirCrear = () => {
    setForm({ nombre: '', correo: '', rol: 'empleado', contrasena: generarContrasena() });
    setErroresForm({});
    setDialogo({ tipo: 'crear' });
  };
  const abrirEditar = (u: Usuario) => {
    setForm({ nombre: u.nombre, correo: u.correo, rol: u.rol, contrasena: '' });
    setErroresForm({});
    setDialogo({ tipo: 'editar', usuario: u });
  };

  const guardarCrear = async () => {
    const parsed = crearSchema.safeParse(form);
    if (!parsed.success) {
      const errs: Record<string, string> = {};
      parsed.error.issues.forEach((i) => {
        errs[String(i.path[0])] = i.message;
      });
      setErroresForm(errs);
      return;
    }
    try {
      await crear.mutateAsync(parsed.data);
      toast.notificarExito('Usuario creado');
      setDialogo(null);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al crear usuario');
    }
  };

  const guardarEditar = async (u: Usuario) => {
    const schema = z.object({
      nombre: z.string().trim().min(1, 'Nombre requerido'),
      rol: z.enum(['admin', 'tecnico', 'empleado']),
    });
    const parsed = schema.safeParse({ nombre: form.nombre, rol: form.rol });
    if (!parsed.success) {
      const errs: Record<string, string> = {};
      parsed.error.issues.forEach((i) => {
        errs[String(i.path[0])] = i.message;
      });
      setErroresForm(errs);
      return;
    }
    try {
      await actualizar.mutateAsync({ id: u.id, datos: parsed.data });
      toast.notificarExito('Usuario actualizado');
      setDialogo(null);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al actualizar');
    }
  };

  const confirmarAccion = async () => {
    if (!dialogo || dialogo.tipo !== 'confirmar') return;
    try {
      if (dialogo.accion === 'desactivar') await desactivar.mutateAsync(dialogo.usuario.id);
      else await activar.mutateAsync(dialogo.usuario.id);
      toast.notificarExito(
        dialogo.accion === 'desactivar' ? 'Usuario desactivado' : 'Usuario activado',
      );
      setDialogo(null);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error');
    }
  };

  return (
    <div>
      <div className="mb-6 flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-semibold text-texto">Usuarios</h1>
          <p className="text-[14px] text-texto-secundario">
            Gestiona usuarios y roles del sistema.
          </p>
        </div>
        <Button onClick={abrirCrear}>Nuevo usuario</Button>
      </div>

      <Card className="p-4">
        <div className="mb-4 flex flex-wrap gap-3">
          <div className="min-w-[220px] flex-1">
            <Input
              placeholder="Buscar por nombre o correo"
              value={busqueda}
              onChange={(e) => setBusqueda(e.target.value)}
            />
          </div>
          <div className="w-[180px]">
            <Select value={filtroRol} onChange={(e) => setFiltroRol(e.target.value)}>
              <option value="todos">Todos los roles</option>
              {ROLES.map((r) => (
                <option key={r} value={r}>
                  {NOMBRE_ROL[r]}
                </option>
              ))}
            </Select>
          </div>
        </div>

        {isLoading ? (
          <div className="space-y-2">
            {[...Array(5)].map((_, i) => (
              <Skeleton key={i} className="h-12 w-full" />
            ))}
          </div>
        ) : null}
        {error ? (
          <p className="text-[14px] text-error">
            {error instanceof Error ? error.message : 'Error al cargar'}
          </p>
        ) : null}
        {!isLoading && !error && usuarios.length === 0 ? (
          <EstadoVacio
            titulo="No hay usuarios"
            descripcion="Crea el primer usuario o ajusta los filtros."
          />
        ) : null}
        {!isLoading && usuarios.length > 0 ? (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-[14px]">
              <thead>
                <tr className="border-b border-borde text-[12px] uppercase tracking-[0.04em] text-texto-secundario">
                  <th className="px-3 py-3 font-medium">Nombre</th>
                  <th className="px-3 py-3 font-medium">Correo</th>
                  <th className="px-3 py-3 font-medium">Rol</th>
                  <th className="px-3 py-3 font-medium">Estado</th>
                  <th className="px-3 py-3 font-medium text-right">Acciones</th>
                </tr>
              </thead>
              <tbody>
                {usuarios.map((u) => {
                  const soyYo = u.id === miId;
                  return (
                    <tr
                      key={u.id}
                      className="group border-b border-borde last:border-0 hover:bg-hover-fila"
                    >
                      <td className="px-3 py-3 text-texto">
                        {u.nombre}
                        {soyYo ? (
                          <span className="ml-2 text-[12px] text-texto-secundario">(tú)</span>
                        ) : null}
                      </td>
                      <td className="px-3 py-3 text-texto-secundario">{u.correo}</td>
                      <td className="px-3 py-3 text-texto">{NOMBRE_ROL[u.rol]}</td>
                      <td className="px-3 py-3">
                        <Badge tono={u.activo ? 'exito' : 'neutral'}>
                          {u.activo ? 'Activo' : 'Inactivo'}
                        </Badge>
                      </td>
                      <td className="px-3 py-3">
                        <div className="flex justify-end gap-2 opacity-100 md:opacity-0 md:group-hover:opacity-100 transition-opacity">
                          <Button
                            variante="secundario"
                            className="px-3 py-1.5 text-[12px]"
                            onClick={() => abrirEditar(u)}
                          >
                            Editar
                          </Button>
                          {!soyYo ? (
                            u.activo ? (
                              <Button
                                variante="secundario"
                                className="px-3 py-1.5 text-[12px]"
                                onClick={() =>
                                  setDialogo({
                                    tipo: 'confirmar',
                                    usuario: u,
                                    accion: 'desactivar',
                                  })
                                }
                              >
                                Desactivar
                              </Button>
                            ) : (
                              <Button
                                variante="secundario"
                                className="px-3 py-1.5 text-[12px]"
                                onClick={() =>
                                  setDialogo({ tipo: 'confirmar', usuario: u, accion: 'activar' })
                                }
                              >
                                Activar
                              </Button>
                            )
                          ) : null}
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}
      </Card>

      <Dialogo
        abierto={dialogo?.tipo === 'crear' || dialogo?.tipo === 'editar'}
        titulo={dialogo?.tipo === 'editar' ? 'Editar usuario' : 'Nuevo usuario'}
        onCerrar={() => setDialogo(null)}
      >
        <div className="space-y-4">
          <div>
            <Label htmlFor="u-nombre">Nombre</Label>
            <Input
              id="u-nombre"
              value={form.nombre}
              onChange={(e) => setForm({ ...form, nombre: e.target.value })}
            />
            {erroresForm.nombre ? (
              <p className="mt-1 text-[12px] text-error">{erroresForm.nombre}</p>
            ) : null}
          </div>
          {dialogo?.tipo === 'crear' ? (
            <div>
              <Label htmlFor="u-correo">Correo</Label>
              <Input
                id="u-correo"
                type="email"
                value={form.correo}
                onChange={(e) => setForm({ ...form, correo: e.target.value })}
              />
              {erroresForm.correo ? (
                <p className="mt-1 text-[12px] text-error">{erroresForm.correo}</p>
              ) : null}
            </div>
          ) : null}
          <div>
            <Label htmlFor="u-rol">Rol</Label>
            <Select
              id="u-rol"
              value={form.rol}
              onChange={(e) => setForm({ ...form, rol: e.target.value as Rol })}
              disabled={dialogo?.tipo === 'editar' && dialogo.usuario.id === miId}
            >
              {ROLES.map((r) => (
                <option key={r} value={r}>
                  {NOMBRE_ROL[r]}
                </option>
              ))}
            </Select>
            {dialogo?.tipo === 'editar' && dialogo.usuario.id === miId ? (
              <p className="mt-1 text-[12px] text-texto-secundario">
                No puedes cambiar tu propio rol.
              </p>
            ) : null}
          </div>
          {dialogo?.tipo === 'crear' ? (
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
              {erroresForm.contrasena ? (
                <p className="mt-1 text-[12px] text-error">{erroresForm.contrasena}</p>
              ) : null}
            </div>
          ) : null}
          <div className="flex justify-end gap-2 pt-2">
            <Button variante="secundario" onClick={() => setDialogo(null)}>
              Cancelar
            </Button>
            <Button
              onClick={() =>
                dialogo?.tipo === 'crear'
                  ? guardarCrear()
                  : dialogo?.tipo === 'editar' && guardarEditar(dialogo.usuario)
              }
              disabled={crear.isPending || actualizar.isPending}
            >
              Guardar
            </Button>
          </div>
        </div>
      </Dialogo>

      <Dialogo
        abierto={dialogo?.tipo === 'confirmar'}
        titulo={
          dialogo?.tipo === 'confirmar' && dialogo.accion === 'desactivar'
            ? 'Desactivar usuario'
            : 'Activar usuario'
        }
        onCerrar={() => setDialogo(null)}
      >
        {dialogo?.tipo === 'confirmar' ? (
          <div>
            <p className="text-[14px] text-texto-secundario">
              {dialogo.accion === 'desactivar'
                ? `¿Desactivar a ${dialogo.usuario.nombre}? No podrá iniciar sesión.`
                : `¿Activar a ${dialogo.usuario.nombre}?`}
            </p>
            <div className="mt-5 flex justify-end gap-2">
              <Button variante="secundario" onClick={() => setDialogo(null)}>
                Cancelar
              </Button>
              <Button
                variante={dialogo.accion === 'desactivar' ? 'peligro' : 'primario'}
                onClick={confirmarAccion}
                disabled={desactivar.isPending || activar.isPending}
              >
                Confirmar
              </Button>
            </div>
          </div>
        ) : null}
      </Dialogo>
    </div>
  );
}

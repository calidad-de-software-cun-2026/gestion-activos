// Pantalla de usuarios admin. Capa: módulo usuarios/presentación (RF-02).
import { useMemo, useState } from 'react';
import { usePerfil } from '../../shared/layout/usePerfil';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { Input } from '../../shared/ui/input';
import { Select } from '../../shared/ui/select';
import { Skeleton } from '../../shared/ui/skeleton';
import { Badge } from '../../shared/ui/badge';
import { useToast } from '../../shared/ui/toast';
import { EstadoVacio } from '../../shared/ui/vacio';
import { TablaDatos, type Columna } from '../../shared/ui/tabla';
import { BotonConfirmar } from '../../shared/ui/confirmar';
import { useActivarUsuario, useDesactivarUsuario, useUsuarios } from './useUsuarios';
import { NOMBRE_ROL, ROLES } from './usuarios.constantes';
import { DialogoRestablecerContrasena } from './DialogoRestablecerContrasena';
import { DialogoUsuario } from './DialogoUsuario';
import type { Usuario } from './usuarios.api';

const BOTON = 'px-3 py-1.5 text-[12px]';

/** Página CRUD de usuarios. Usada por ruta /usuarios (RF-02). */
export function UsuariosPagina() {
  const perfil = usePerfil();
  const miId = perfil.id;
  const { data, isLoading, error } = useUsuarios();
  const desactivar = useDesactivarUsuario();
  const activar = useActivarUsuario();
  const toast = useToast();

  const [busqueda, setBusqueda] = useState('');
  const [filtroRol, setFiltroRol] = useState<string>('todos');
  const [formulario, setFormulario] = useState<
    null | { tipo: 'crear' } | { tipo: 'editar'; usuario: Usuario }
  >(null);
  const [confirmar, setConfirmar] = useState<{
    usuario: Usuario;
    accion: 'desactivar' | 'activar';
  } | null>(null);
  const [restablecer, setRestablecer] = useState<Usuario | null>(null);

  const usuarios = useMemo(() => {
    const q = busqueda.trim().toLowerCase();
    return (data ?? []).filter((u) => {
      const rolOk = filtroRol === 'todos' || u.rol === filtroRol;
      const qOk = !q || u.nombre.toLowerCase().includes(q) || u.correo.toLowerCase().includes(q);
      return rolOk && qOk;
    });
  }, [data, busqueda, filtroRol]);

  const confirmarAccion = async () => {
    if (!confirmar) return;
    try {
      if (confirmar.accion === 'desactivar') await desactivar.mutateAsync(confirmar.usuario.id);
      else await activar.mutateAsync(confirmar.usuario.id);
      toast.notificarExito(
        confirmar.accion === 'desactivar' ? 'Usuario desactivado' : 'Usuario activado',
      );
      setConfirmar(null);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error');
    }
  };

  const columnas: Columna<Usuario>[] = [
    {
      clave: 'nombre',
      encabezado: 'Nombre',
      renderizar: (u) => (
        <>
          {u.nombre}
          {u.id === miId ? (
            <span className="ml-2 text-[12px] text-texto-secundario">(tú)</span>
          ) : null}
        </>
      ),
    },
    {
      clave: 'correo',
      encabezado: 'Correo',
      renderizar: (u) => <span className="text-texto-secundario">{u.correo}</span>,
    },
    { clave: 'rol', encabezado: 'Rol', renderizar: (u) => NOMBRE_ROL[u.rol] },
    {
      clave: 'estado',
      encabezado: 'Estado',
      renderizar: (u) => (
        <Badge tono={u.activo ? 'exito' : 'neutral'}>{u.activo ? 'Activo' : 'Inactivo'}</Badge>
      ),
    },
    {
      clave: 'acciones',
      encabezado: 'Acciones',
      alineacion: 'derecha',
      renderizar: (u) => (
        <div className="flex justify-end gap-2 opacity-100 transition-opacity md:opacity-0 md:group-hover:opacity-100">
          <Button
            variante="secundario"
            className={BOTON}
            onClick={() => setFormulario({ tipo: 'editar', usuario: u })}
          >
            Editar
          </Button>
          {u.id !== miId ? (
            <Button
              variante="secundario"
              className={BOTON}
              onClick={() =>
                setConfirmar({ usuario: u, accion: u.activo ? 'desactivar' : 'activar' })
              }
            >
              {u.activo ? 'Desactivar' : 'Activar'}
            </Button>
          ) : null}
          {u.id !== miId && u.activo ? (
            <Button
              variante="secundario"
              className={BOTON}
              onClick={() => setRestablecer(u)}
            >
              Restablecer clave
            </Button>
          ) : null}
        </div>
      ),
    },
  ];

  return (
    <div>
      <div className="mb-6 flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-semibold text-texto">Usuarios</h1>
          <p className="text-[14px] text-texto-secundario">
            Gestiona usuarios y roles del sistema.
          </p>
        </div>
        <Button onClick={() => setFormulario({ tipo: 'crear' })}>Nuevo usuario</Button>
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
        ) : error ? (
          <p className="text-[14px] text-error">
            {error instanceof Error ? error.message : 'Error al cargar'}
          </p>
        ) : (
          <TablaDatos
            columnas={columnas}
            filas={usuarios}
            claveFila={(u) => u.id}
            estadoVacio={
              <EstadoVacio
                titulo="No hay usuarios"
                descripcion="Crea el primer usuario o ajusta los filtros."
              />
            }
          />
        )}
      </Card>

      {formulario ? (
        <DialogoUsuario
          key={formulario.tipo === 'editar' ? formulario.usuario.id : 'nuevo'}
          modo={formulario}
          miId={miId}
          onCerrar={() => setFormulario(null)}
        />
      ) : null}
      <BotonConfirmar
        abierto={!!confirmar}
        titulo={confirmar?.accion === 'desactivar' ? 'Desactivar usuario' : 'Activar usuario'}
        mensaje={
          confirmar?.accion === 'desactivar'
            ? `¿Desactivar a ${confirmar.usuario.nombre}? No podrá iniciar sesión.`
            : `¿Activar a ${confirmar?.usuario.nombre ?? ''}?`
        }
        peligro={confirmar?.accion === 'desactivar'}
        onCerrar={() => setConfirmar(null)}
        onConfirmar={confirmarAccion}
        cargando={desactivar.isPending || activar.isPending}
      />
      {restablecer ? (
        <DialogoRestablecerContrasena
          key={restablecer.id}
          usuario={restablecer}
          onCerrar={() => setRestablecer(null)}
        />
      ) : null}
    </div>
  );
}

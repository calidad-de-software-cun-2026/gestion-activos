// Pantalla de equipos admin. Capa: módulo equipos/presentación (RF-03/RF-04).
import { useMemo, useState } from 'react';
import { z } from 'zod';
import { Link } from 'react-router-dom';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { Dialogo } from '../../shared/ui/dialogo';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import { Select } from '../../shared/ui/select';
import { Skeleton } from '../../shared/ui/skeleton';
import { BadgeEstadoEquipo } from '../../shared/ui/badge';
import { EstadoVacio } from '../../shared/ui/vacio';
import { useToast } from '../../shared/ui/toast';
import {
  useActualizarEquipo,
  useCrearEquipo,
  useEmpleadosActivos,
  useEquipos,
  useQrEquipo,
} from './useEquipos';
import type { Equipo } from './equipos.api';

const TIPOS = [
  'Portátil',
  'Monitor',
  'Impresora',
  'Teclado',
  'Mouse',
  'Tablet',
  'Proyector',
  'Otro',
];
const ESTADOS = ['disponible', 'asignado', 'en_mantenimiento', 'dado_de_baja'] as const;
const NOMBRE_ESTADO: Record<string, string> = {
  disponible: 'Disponible',
  asignado: 'Asignado',
  en_mantenimiento: 'En mantenimiento',
  dado_de_baja: 'Dado de baja',
};
const crearSchema = z.object({
  tipo: z.string().trim().min(1, 'Tipo requerido'),
  marca: z.string().optional(),
  modelo: z.string().optional(),
  serial: z.string().optional(),
  ubicacion: z.string().optional(),
});

/** Página de gestión de equipos. Usada por ruta /equipos (RF-03). */
export function EquiposPagina() {
  const { data, isLoading, error } = useEquipos();
  const empleados = useEmpleadosActivos();
  const crear = useCrearEquipo();
  const actualizar = useActualizarEquipo();
  const qrMut = useQrEquipo();
  const toast = useToast();

  const [busqueda, setBusqueda] = useState('');
  const [filtroEstado, setFiltroEstado] = useState('todos');
  const [filtroTipo, setFiltroTipo] = useState('todos');
  const [seleccion, setSeleccion] = useState<Record<string, boolean>>({});
  const [dialogo, setDialogo] = useState<
    | null
    | { tipo: 'crear' }
    | { tipo: 'asignar'; equipo: Equipo }
    | { tipo: 'qr'; equipo: Equipo; url: string }
    | {
        tipo: 'confirmar';
        equipo: Equipo;
        accion: 'baja' | 'mantenimiento' | 'disponible' | 'devolver';
      }
  >(null);
  const [form, setForm] = useState({
    tipo: 'Portátil',
    marca: '',
    modelo: '',
    serial: '',
    ubicacion: '',
  });
  const [asignadoA, setAsignadoA] = useState('');
  const [erroresForm, setErroresForm] = useState<Record<string, string>>({});

  const equipos = useMemo(() => {
    const q = busqueda.trim().toLowerCase();
    return (data ?? []).filter((e) => {
      const estadoOk = filtroEstado === 'todos' || e.estado === filtroEstado;
      const tipoOk = filtroTipo === 'todos' || e.tipo === filtroTipo;
      const qOk =
        !q ||
        [e.codigo, e.serial, e.marca, e.modelo, e.tipo].some((v) =>
          (v ?? '').toLowerCase().includes(q),
        );
      return estadoOk && tipoOk && qOk;
    });
  }, [data, busqueda, filtroEstado, filtroTipo]);

  const abrirCrear = () => {
    setForm({ tipo: 'Portátil', marca: '', modelo: '', serial: '', ubicacion: '' });
    setErroresForm({});
    setDialogo({ tipo: 'crear' });
  };

  const abrirQr = async (equipo: Equipo) => {
    try {
      const blob = await qrMut.mutateAsync(equipo.id);
      setDialogo({ tipo: 'qr', equipo, url: URL.createObjectURL(blob) });
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'No se pudo cargar el QR');
    }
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
      const equipo = await crear.mutateAsync(parsed.data);
      toast.notificarExito(`Equipo ${equipo.codigo} creado`);
      setDialogo(null);
      await abrirQr(equipo); // puerta de la fase
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al crear equipo');
    }
  };

  const ejecutarConfirmado = async () => {
    if (!dialogo || dialogo.tipo !== 'confirmar') return;
    const { equipo, accion } = dialogo;
    try {
      if (accion === 'baja')
        await actualizar.mutateAsync({
          id: equipo.id,
          datos: { estado: 'dado_de_baja', asignado_a: null },
        });
      if (accion === 'mantenimiento')
        await actualizar.mutateAsync({ id: equipo.id, datos: { estado: 'en_mantenimiento' } });
      if (accion === 'disponible')
        await actualizar.mutateAsync({ id: equipo.id, datos: { estado: 'disponible' } });
      if (accion === 'devolver')
        await actualizar.mutateAsync({
          id: equipo.id,
          datos: { estado: 'disponible', asignado_a: null },
        });
      toast.notificarExito('Equipo actualizado');
      setDialogo(null);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al actualizar');
    }
  };

  const guardarAsignacion = async () => {
    if (!dialogo || dialogo.tipo !== 'asignar' || !asignadoA) return;
    try {
      await actualizar.mutateAsync({
        id: dialogo.equipo.id,
        datos: { asignado_a: asignadoA, estado: 'asignado' },
      });
      toast.notificarExito('Equipo asignado');
      setDialogo(null);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al asignar');
    }
  };

  const imprimirQr = (url: string, codigo: string) => {
    const w = window.open('', '_blank');
    if (!w) return;
    w.document.write(
      `<!doctype html><html><head><title>${codigo}</title><style>@page{size:5cm 5cm;margin:0}body{margin:0;display:flex;align-items:center;justify-content:center;height:100vh}img{width:4.6cm;height:4.6cm;object-fit:contain}</style></head><body><img src="${url}" onload="window.print();window.close()" /></body></html>`,
    );
    w.document.close();
  };

  const imprimirSeleccion = async () => {
    const ids = Object.entries(seleccion)
      .filter(([, v]) => v)
      .map(([k]) => k);
    if (ids.length === 0) return;
    // Se abre antes de las descargas: tras un await el navegador lo trataría como popup.
    const w = window.open('', '_blank');
    if (!w) {
      toast.notificarError('Permite las ventanas emergentes para imprimir');
      return;
    }
    w.document.write('<p style="font-family:sans-serif">Generando etiquetas…</p>');
    try {
      const items = await Promise.all(
        ids.map(async (id) => {
          const eq = (data ?? []).find((e) => e.id === id);
          const blob = await qrMut.mutateAsync(id);
          return { codigo: eq?.codigo ?? id, url: URL.createObjectURL(blob) };
        }),
      );
      const imgs = items
        .map((i) => `<div class="et"><img src="${i.url}"/><div>${i.codigo}</div></div>`)
        .join('');
      w.document.open();
      w.document.write(
        `<!doctype html><html><head><title>QRs</title><style>@page{size:A4;margin:1cm}body{font-family:sans-serif}.grid{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}.et{border:1px solid #ddd;padding:8px;text-align:center}img{width:4.5cm;height:4.5cm;object-fit:contain}div{font-size:12px;margin-top:4px}</style></head><body><div class="grid">${imgs}</div><script>window.onload=()=>{window.print();}</script></body></html>`,
      );
      w.document.close();
    } catch (e) {
      w.close();
      toast.notificarError(e instanceof Error ? e.message : 'Error al generar QRs');
    }
  };

  const seleccionados = Object.values(seleccion).filter(Boolean).length;

  return (
    <div>
      <div className="mb-6 flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-[24px] font-semibold text-texto">Equipos</h1>
          <p className="text-[14px] text-texto-secundario">Inventario y asignación de equipos.</p>
        </div>
        <div className="flex gap-2">
          {seleccionados > 0 ? (
            <Button variante="secundario" onClick={imprimirSeleccion}>
              Imprimir QR ({seleccionados})
            </Button>
          ) : null}
          <Button onClick={abrirCrear}>Nuevo equipo</Button>
        </div>
      </div>

      <Card className="p-4">
        <div className="mb-4 flex flex-wrap gap-3">
          <div className="min-w-[220px] flex-1">
            <Input
              placeholder="Buscar por código, serial, marca"
              value={busqueda}
              onChange={(e) => setBusqueda(e.target.value)}
            />
          </div>
          <div className="w-[180px]">
            <Select value={filtroEstado} onChange={(e) => setFiltroEstado(e.target.value)}>
              <option value="todos">Todos los estados</option>
              {ESTADOS.map((s) => (
                <option key={s} value={s}>
                  {NOMBRE_ESTADO[s]}
                </option>
              ))}
            </Select>
          </div>
          <div className="w-[180px]">
            <Select value={filtroTipo} onChange={(e) => setFiltroTipo(e.target.value)}>
              <option value="todos">Todos los tipos</option>
              {TIPOS.map((t) => (
                <option key={t} value={t}>
                  {t}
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
        {!isLoading && !error && equipos.length === 0 ? (
          <EstadoVacio
            titulo="No hay equipos"
            descripcion="Crea el primer equipo o ajusta los filtros."
          />
        ) : null}
        {!isLoading && equipos.length > 0 ? (
          <div className="overflow-x-auto">
            <table className="w-full text-left text-[14px]">
              <thead>
                <tr className="border-b border-borde text-[12px] uppercase tracking-[0.04em] text-texto-secundario">
                  <th className="px-3 py-3"></th>
                  <th className="px-3 py-3 font-medium">Código</th>
                  <th className="px-3 py-3 font-medium">Tipo</th>
                  <th className="px-3 py-3 font-medium">Marca / Modelo</th>
                  <th className="px-3 py-3 font-medium">Ubicación</th>
                  <th className="px-3 py-3 font-medium">Estado</th>
                  <th className="px-3 py-3 font-medium">Asignado a</th>
                  <th className="px-3 py-3 font-medium text-right">Acciones</th>
                </tr>
              </thead>
              <tbody>
                {equipos.map((e) => (
                  <tr
                    key={e.id}
                    className="group border-b border-borde last:border-0 hover:bg-hover-fila"
                  >
                    <td className="px-3 py-3">
                      <input
                        type="checkbox"
                        checked={!!seleccion[e.id]}
                        onChange={(ev) => setSeleccion({ ...seleccion, [e.id]: ev.target.checked })}
                      />
                    </td>
                    <td className="px-3 py-3 font-medium text-texto tabular-nums">
                      <Link className="hover:text-primario" to={`/equipos/${e.id}`}>
                        {e.codigo}
                      </Link>
                    </td>
                    <td className="px-3 py-3 text-texto">{e.tipo}</td>
                    <td className="px-3 py-3 text-texto-secundario">
                      {[e.marca, e.modelo].filter(Boolean).join(' ') || '—'}
                    </td>
                    <td className="px-3 py-3 text-texto-secundario">{e.ubicacion || '—'}</td>
                    <td className="px-3 py-3">
                      <BadgeEstadoEquipo estado={e.estado} />
                    </td>
                    <td className="px-3 py-3 text-texto-secundario">{e.asignado?.nombre || '—'}</td>
                    <td className="px-3 py-3">
                      <div className="flex justify-end gap-2 opacity-100 md:opacity-0 md:group-hover:opacity-100 transition-opacity">
                        <Button
                          variante="secundario"
                          className="px-3 py-1.5 text-[12px]"
                          onClick={() => abrirQr(e)}
                        >
                          QR
                        </Button>
                        {e.estado !== 'dado_de_baja' ? (
                          <Button
                            variante="secundario"
                            className="px-3 py-1.5 text-[12px]"
                            onClick={() => {
                              setAsignadoA('');
                              setDialogo({ tipo: 'asignar', equipo: e });
                            }}
                          >
                            Asignar
                          </Button>
                        ) : null}
                        {e.asignado_a ? (
                          <Button
                            variante="secundario"
                            className="px-3 py-1.5 text-[12px]"
                            onClick={() =>
                              setDialogo({ tipo: 'confirmar', equipo: e, accion: 'devolver' })
                            }
                          >
                            Devolver
                          </Button>
                        ) : null}
                        {e.estado !== 'en_mantenimiento' && e.estado !== 'dado_de_baja' ? (
                          <Button
                            variante="secundario"
                            className="px-3 py-1.5 text-[12px]"
                            onClick={() =>
                              setDialogo({ tipo: 'confirmar', equipo: e, accion: 'mantenimiento' })
                            }
                          >
                            Mantenimiento
                          </Button>
                        ) : null}
                        {e.estado === 'en_mantenimiento' ? (
                          <Button
                            variante="secundario"
                            className="px-3 py-1.5 text-[12px]"
                            onClick={() =>
                              setDialogo({ tipo: 'confirmar', equipo: e, accion: 'disponible' })
                            }
                          >
                            Disponible
                          </Button>
                        ) : null}
                        {e.estado !== 'asignado' && e.estado !== 'dado_de_baja' ? (
                          <Button
                            variante="secundario"
                            className="px-3 py-1.5 text-[12px]"
                            onClick={() =>
                              setDialogo({ tipo: 'confirmar', equipo: e, accion: 'baja' })
                            }
                          >
                            Dar de baja
                          </Button>
                        ) : null}
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}
      </Card>

      <Dialogo
        abierto={dialogo?.tipo === 'crear'}
        titulo="Nuevo equipo"
        onCerrar={() => setDialogo(null)}
      >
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
              {TIPOS.map((t) => (
                <option key={t} value={t} />
              ))}
            </datalist>
            {erroresForm.tipo ? (
              <p className="mt-1 text-[12px] text-error">{erroresForm.tipo}</p>
            ) : null}
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <Label htmlFor="e-marca">Marca</Label>
              <Input
                id="e-marca"
                value={form.marca}
                onChange={(e) => setForm({ ...form, marca: e.target.value })}
              />
            </div>
            <div>
              <Label htmlFor="e-modelo">Modelo</Label>
              <Input
                id="e-modelo"
                value={form.modelo}
                onChange={(e) => setForm({ ...form, modelo: e.target.value })}
              />
            </div>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <Label htmlFor="e-serial">Serial</Label>
              <Input
                id="e-serial"
                value={form.serial}
                onChange={(e) => setForm({ ...form, serial: e.target.value })}
              />
            </div>
            <div>
              <Label htmlFor="e-ubicacion">Ubicación</Label>
              <Input
                id="e-ubicacion"
                value={form.ubicacion}
                onChange={(e) => setForm({ ...form, ubicacion: e.target.value })}
              />
            </div>
          </div>
          <p className="text-[12px] text-texto-secundario">
            El código se genera automáticamente al guardar.
          </p>
          <div className="flex justify-end gap-2">
            <Button variante="secundario" onClick={() => setDialogo(null)}>
              Cancelar
            </Button>
            <Button onClick={guardarCrear} disabled={crear.isPending}>
              Guardar
            </Button>
          </div>
        </div>
      </Dialogo>

      <Dialogo
        abierto={dialogo?.tipo === 'asignar'}
        titulo="Asignar equipo"
        onCerrar={() => setDialogo(null)}
      >
        {dialogo?.tipo === 'asignar' ? (
          <div className="space-y-4">
            <p className="text-[14px] text-texto-secundario">
              Asignar <span className="font-medium text-texto">{dialogo.equipo.codigo}</span> a un
              empleado activo.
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
              <Button variante="secundario" onClick={() => setDialogo(null)}>
                Cancelar
              </Button>
              <Button onClick={guardarAsignacion} disabled={!asignadoA || actualizar.isPending}>
                Asignar
              </Button>
            </div>
          </div>
        ) : null}
      </Dialogo>

      <Dialogo
        abierto={dialogo?.tipo === 'qr'}
        titulo={dialogo?.tipo === 'qr' ? `QR ${dialogo.equipo.codigo}` : 'QR'}
        onCerrar={() => {
          if (dialogo?.tipo === 'qr') URL.revokeObjectURL(dialogo.url);
          setDialogo(null);
        }}
      >
        {dialogo?.tipo === 'qr' ? (
          <div className="flex flex-col items-center gap-4">
            <img
              src={dialogo.url}
              alt={`QR ${dialogo.equipo.codigo}`}
              className="h-[280px] w-[280px] rounded-control border border-borde bg-white object-contain"
            />
            <div className="text-[14px] text-texto-secundario">
              {dialogo.equipo.tipo}
              {dialogo.equipo.marca ? ` · ${dialogo.equipo.marca}` : ''}
            </div>
            <div className="flex gap-2">
              <Button
                variante="secundario"
                onClick={() => {
                  const a = document.createElement('a');
                  a.href = dialogo.url;
                  a.download = `${dialogo.equipo.codigo}.png`;
                  a.click();
                }}
              >
                Descargar PNG
              </Button>
              <Button onClick={() => imprimirQr(dialogo.url, dialogo.equipo.codigo)}>
                Imprimir
              </Button>
            </div>
          </div>
        ) : null}
      </Dialogo>

      <Dialogo
        abierto={dialogo?.tipo === 'confirmar'}
        titulo="Confirmar acción"
        onCerrar={() => setDialogo(null)}
      >
        {dialogo?.tipo === 'confirmar' ? (
          <div>
            <p className="text-[14px] text-texto-secundario">
              {dialogo.accion === 'baja' &&
                `¿Dar de baja ${dialogo.equipo.codigo}? Esta acción no se puede deshacer desde la interfaz.`}
              {dialogo.accion === 'mantenimiento' &&
                `¿Enviar ${dialogo.equipo.codigo} a mantenimiento?`}
              {dialogo.accion === 'disponible' &&
                `¿Marcar ${dialogo.equipo.codigo} como disponible?`}
              {dialogo.accion === 'devolver' &&
                `¿Devolver ${dialogo.equipo.codigo} y marcarlo disponible?`}
            </p>
            <div className="mt-5 flex justify-end gap-2">
              <Button variante="secundario" onClick={() => setDialogo(null)}>
                Cancelar
              </Button>
              <Button
                variante={dialogo.accion === 'baja' ? 'peligro' : 'primario'}
                onClick={ejecutarConfirmado}
                disabled={actualizar.isPending}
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

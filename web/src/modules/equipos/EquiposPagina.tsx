// Pantalla de equipos admin. Capa: módulo equipos/presentación (RF-03/RF-04).
import { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { Input } from '../../shared/ui/input';
import { Select } from '../../shared/ui/select';
import { Skeleton } from '../../shared/ui/skeleton';
import { BadgeEstadoEquipo } from '../../shared/ui/badge';
import { EstadoVacio } from '../../shared/ui/vacio';
import { TablaDatos, type Columna } from '../../shared/ui/tabla';
import { BotonConfirmar } from '../../shared/ui/confirmar';
import { useToast } from '../../shared/ui/toast';
import { useActualizarEquipo, useEquipos, useQrEquipo } from './useEquipos';
import {
  ESTADOS_EQUIPO,
  NOMBRE_ESTADO_EQUIPO,
  TIPOS_EQUIPO,
  mensajeAccionEquipo,
  type AccionEquipo,
} from './equipos.constantes';
import { imprimirEtiquetas } from './impresionQr';
import { DialogoNuevoEquipo } from './DialogoNuevoEquipo';
import { DialogoAsignarEquipo } from './DialogoAsignarEquipo';
import { DialogoQrEquipo } from './DialogoQrEquipo';
import type { Equipo, EquipoActualizar } from './equipos.api';

const CAMBIOS: Record<AccionEquipo, EquipoActualizar> = {
  baja: { estado: 'dado_de_baja', asignado_a: null },
  mantenimiento: { estado: 'en_mantenimiento' },
  disponible: { estado: 'disponible' },
  devolver: { estado: 'disponible', asignado_a: null },
};
const BOTON = 'px-3 py-1.5 text-[12px]';

/** Página de gestión de equipos. Usada por ruta /equipos (RF-03). */
export function EquiposPagina() {
  const [pagina, setPagina] = useState(1);
  const { data: todos = [], isLoading, error } = useEquipos();
  const porPagina = 20;

  const actualizar = useActualizarEquipo();
  const qrMut = useQrEquipo();
  const toast = useToast();

  const [busqueda, setBusqueda] = useState('');
  const [filtroEstado, setFiltroEstado] = useState('todos');
  const [filtroTipo, setFiltroTipo] = useState('todos');
  const [seleccion, setSeleccion] = useState<Record<string, boolean>>({});
  const [creando, setCreando] = useState(false);
  const [asignando, setAsignando] = useState<Equipo | null>(null);
  const [qr, setQr] = useState<{ equipo: Equipo; url: string } | null>(null);
  const [confirmar, setConfirmar] = useState<{ equipo: Equipo; accion: AccionEquipo } | null>(null);

  const equiposFiltrados = useMemo(() => {
    const q = busqueda.trim().toLowerCase();
    return (todos ?? []).filter((e) => {
      const estadoOk = filtroEstado === 'todos' || e.estado === filtroEstado;
      const tipoOk = filtroTipo === 'todos' || e.tipo === filtroTipo;
      const qOk =
        !q ||
        [e.codigo, e.serial, e.marca, e.modelo, e.tipo].some((v) =>
          (v ?? '').toLowerCase().includes(q),
        );
      return estadoOk && tipoOk && qOk;
    });
  }, [todos, busqueda, filtroEstado, filtroTipo]);

  const total = equiposFiltrados.length;
  const paginas = Math.max(1, Math.ceil(total / porPagina));
  // La página se ajusta si los filtros dejan menos resultados.
  const paginaActual = Math.min(pagina, paginas);
  const equipos = equiposFiltrados.slice((paginaActual - 1) * porPagina, paginaActual * porPagina);

  /** Cambiar un filtro vuelve a la primera página. */
  const cambiarFiltro = (aplicar: () => void) => {
    aplicar();
    setPagina(1);
  };

  const abrirQr = async (equipo: Equipo) => {
    try {
      const blob = await qrMut.mutateAsync(equipo.id);
      setQr({ equipo, url: URL.createObjectURL(blob) });
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'No se pudo cargar el QR');
    }
  };

  const ejecutarConfirmado = async () => {
    if (!confirmar) return;
    try {
      await actualizar.mutateAsync({ id: confirmar.equipo.id, datos: CAMBIOS[confirmar.accion] });
      toast.notificarExito('Equipo actualizado');
      setConfirmar(null);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al actualizar');
    }
  };

  const imprimirSeleccion = async () => {
    const elegidos = (todos ?? []).filter((e) => seleccion[e.id]);
    if (elegidos.length === 0) return;
    try {
      await imprimirEtiquetas(elegidos, (id) => qrMut.mutateAsync(id));
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al generar QRs');
    }
  };

  const seleccionados = Object.values(seleccion).filter(Boolean).length;
  const accion = (e: Equipo, a: AccionEquipo, texto: string) => (
    <Button
      variante="secundario"
      className={BOTON}
      onClick={() => setConfirmar({ equipo: e, accion: a })}
    >
      {texto}
    </Button>
  );

  const columnas: Columna<Equipo>[] = [
    {
      clave: 'sel',
      encabezado: '',
      renderizar: (e) => (
        <input
          type="checkbox"
          aria-label={`Seleccionar ${e.codigo}`}
          checked={!!seleccion[e.id]}
          onChange={(ev) => setSeleccion({ ...seleccion, [e.id]: ev.target.checked })}
        />
      ),
    },
    {
      clave: 'codigo',
      encabezado: 'Código',
      renderizar: (e) => (
        <Link
          className="whitespace-nowrap font-medium tabular-nums hover:text-primario"
          to={`/equipos/${e.id}`}
        >
          {e.codigo}
        </Link>
      ),
    },
    { clave: 'tipo', encabezado: 'Tipo', renderizar: (e) => e.tipo },
    {
      clave: 'marca',
      encabezado: 'Marca / Modelo',
      renderizar: (e) => (
        <span className="text-texto-secundario">
          {[e.marca, e.modelo].filter(Boolean).join(' ') || '—'}
        </span>
      ),
    },
    {
      clave: 'ubicacion',
      encabezado: 'Ubicación',
      renderizar: (e) => <span className="text-texto-secundario">{e.ubicacion || '—'}</span>,
    },
    {
      clave: 'estado',
      encabezado: 'Estado',
      renderizar: (e) => <BadgeEstadoEquipo estado={e.estado} />,
    },
    {
      clave: 'asignado',
      encabezado: 'Asignado a',
      renderizar: (e) => <span className="text-texto-secundario">{e.asignado?.nombre || '—'}</span>,
    },
    {
      clave: 'acciones',
      encabezado: 'Acciones',
      alineacion: 'derecha',
      renderizar: (e) => (
        <div className="flex justify-end gap-2 opacity-100 transition-opacity md:opacity-0 md:group-hover:opacity-100">
          <Button variante="secundario" className={BOTON} onClick={() => abrirQr(e)}>
            QR
          </Button>
          {e.estado !== 'dado_de_baja' ? (
            <Button variante="secundario" className={BOTON} onClick={() => setAsignando(e)}>
              Asignar
            </Button>
          ) : null}
          {e.asignado_a ? accion(e, 'devolver', 'Devolver') : null}
          {e.estado !== 'en_mantenimiento' && e.estado !== 'dado_de_baja'
            ? accion(e, 'mantenimiento', 'Mantenimiento')
            : null}
          {e.estado === 'en_mantenimiento' ? accion(e, 'disponible', 'Disponible') : null}
          {e.estado !== 'asignado' && e.estado !== 'dado_de_baja'
            ? accion(e, 'baja', 'Dar de baja')
            : null}
        </div>
      ),
    },
  ];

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
          <Button onClick={() => setCreando(true)}>Nuevo equipo</Button>
        </div>
      </div>

      <Card className="p-4">
        <div className="mb-4 flex flex-wrap gap-3">
          <div className="min-w-[220px] flex-1">
            <Input
              placeholder="Buscar por código, serial, marca"
              value={busqueda}
              onChange={(e) => cambiarFiltro(() => setBusqueda(e.target.value))}
            />
          </div>
          <div className="w-[180px]">
            <Select
              value={filtroEstado}
              onChange={(e) => cambiarFiltro(() => setFiltroEstado(e.target.value))}
            >
              <option value="todos">Todos los estados</option>
              {ESTADOS_EQUIPO.map((s) => (
                <option key={s} value={s}>
                  {NOMBRE_ESTADO_EQUIPO[s]}
                </option>
              ))}
            </Select>
          </div>
          <div className="w-[180px]">
            <Select
              value={filtroTipo}
              onChange={(e) => cambiarFiltro(() => setFiltroTipo(e.target.value))}
            >
              <option value="todos">Todos los tipos</option>
              {TIPOS_EQUIPO.map((t) => (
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
        ) : error ? (
          <p className="text-[14px] text-error">
            {error instanceof Error ? error.message : 'Error al cargar'}
          </p>
        ) : (
          <TablaDatos
            columnas={columnas}
            filas={equipos}
            claveFila={(e) => e.id}
            estadoVacio={
              <EstadoVacio
                titulo="No hay equipos"
                descripcion="Crea el primer equipo o ajusta los filtros."
              />
            }
          />
        )}

        {paginas > 1 && (
          <div className="mt-4 flex items-center justify-between border-t border-borde pt-4">
            <p className="text-[14px] text-texto-secundario">
              Página {paginaActual} de {paginas} ({total} equipos en total)
            </p>
            <div className="flex gap-2">
              <Button
                variante="secundario"
                disabled={paginaActual === 1 || isLoading}
                onClick={() => setPagina(paginaActual - 1)}
              >
                Anterior
              </Button>
              <Button
                variante="secundario"
                disabled={paginaActual === paginas || isLoading}
                onClick={() => setPagina(paginaActual + 1)}
              >
                Siguiente
              </Button>
            </div>
          </div>
        )}
      </Card>

      <DialogoNuevoEquipo
        abierto={creando}
        onCerrar={() => setCreando(false)}
        onCreado={(equipo) => void abrirQr(equipo)}
      />
      <DialogoAsignarEquipo equipo={asignando} onCerrar={() => setAsignando(null)} />
      <DialogoQrEquipo qr={qr} onCerrar={() => setQr(null)} />
      <BotonConfirmar
        abierto={!!confirmar}
        titulo="Confirmar acción"
        mensaje={confirmar ? mensajeAccionEquipo(confirmar.accion, confirmar.equipo.codigo) : ''}
        peligro={confirmar?.accion === 'baja'}
        onCerrar={() => setConfirmar(null)}
        onConfirmar={ejecutarConfirmado}
        cargando={actualizar.isPending}
      />
    </div>
  );
}

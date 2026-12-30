// Pantalla de equipos admin. Capa: módulo equipos/presentación (RF-03/RF-04).
import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { CircleCheck, CircleX, Eye, QrCode, Undo2, UserPlus, Wrench } from 'lucide-react';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { Input } from '../../shared/ui/input';
import { Select } from '../../shared/ui/select';
import { Skeleton } from '../../shared/ui/skeleton';
import { BadgeEstadoEquipo } from '../../shared/ui/badge';
import { EstadoVacio } from '../../shared/ui/vacio';
import { Paginacion } from '../../shared/ui/paginacion';
import { TablaDatos, type Columna } from '../../shared/ui/tabla';
import { BotonConfirmar } from '../../shared/ui/confirmar';
import { MenuAcciones, type AccionMenu } from '../../shared/ui/menuAcciones';
import { useToast } from '../../shared/ui/toast';
import { useActualizarEquipo, useEquiposPagina, useQrEquipo } from './useEquipos';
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

const POR_PAGINA = 20;
const CAMBIOS: Record<AccionEquipo, EquipoActualizar> = {
  baja: { estado: 'dado_de_baja', asignado_a: null },
  mantenimiento: { estado: 'en_mantenimiento' },
  disponible: { estado: 'disponible' },
  devolver: { estado: 'disponible', asignado_a: null },
};

/** Página de gestión de equipos. Usada por ruta /equipos (RF-03). */
export function EquiposPagina() {
  const [pagina, setPagina] = useState(1);
  const [busqueda, setBusqueda] = useState('');
  const [busquedaAplicada, setBusquedaAplicada] = useState('');
  const [filtroEstado, setFiltroEstado] = useState('todos');
  const [filtroTipo, setFiltroTipo] = useState('todos');

  // Esperamos a que el usuario deje de escribir para no consultar en cada tecla.
  useEffect(() => {
    const texto = busqueda.trim();
    if (texto === busquedaAplicada) return;
    const temporizador = setTimeout(() => {
      setBusquedaAplicada(texto);
      setPagina(1);
    }, 350);
    return () => clearTimeout(temporizador);
  }, [busqueda, busquedaAplicada]);

  const { data, isLoading, isFetching, isPlaceholderData, error, dataUpdatedAt } = useEquiposPagina(
    pagina,
    POR_PAGINA,
    { estado: filtroEstado, tipo: filtroTipo, busqueda: busquedaAplicada },
  );

  const equipos = data?.equipos ?? [];
  const total = data?.total ?? 0;
  const totalPaginas = Math.max(1, Math.ceil(total / POR_PAGINA));
  const paginaActual = Math.min(pagina, totalPaginas);

  // Si los datos reducen el total, volvemos a una página válida.
  useEffect(() => {
    if (pagina > totalPaginas) {
      // eslint-disable-next-line react-hooks/set-state-in-effect -- ajuste defensivo de la página
      setPagina(totalPaginas);
    }
  }, [pagina, totalPaginas]);

  const actualizar = useActualizarEquipo();
  const qrMut = useQrEquipo();
  const toast = useToast();

  // Guardamos el código para poder imprimir QR aunque el equipo no esté en la página actual.
  const [seleccion, setSeleccion] = useState<Record<string, { id: string; codigo: string }>>({});
  const [creando, setCreando] = useState(false);
  const [asignando, setAsignando] = useState<Equipo | null>(null);
  const [qr, setQr] = useState<{ equipo: Equipo; url: string } | null>(null);
  const [confirmar, setConfirmar] = useState<{ equipo: Equipo; accion: AccionEquipo } | null>(null);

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
    const elegidos = Object.values(seleccion);
    if (elegidos.length === 0) return;
    try {
      await imprimirEtiquetas(elegidos, (id) => qrMut.mutateAsync(id));
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al generar QRs');
    }
  };

  // La tabla se vuelve a montar cuando llegan los datos de la página nueva.
  const claveTabla = `${paginaActual}-${isPlaceholderData ? 'cargando' : dataUpdatedAt}`;
  const animarEntrada = !isPlaceholderData;

  const seleccionados = Object.keys(seleccion).length;
  const accionesDe = (e: Equipo): AccionMenu[] => {
    const pedir = (accion: AccionEquipo) => () => setConfirmar({ equipo: e, accion });
    const acciones: AccionMenu[] = [
      { etiqueta: 'Ver detalle', icono: Eye, to: `/equipos/${e.id}` },
      { etiqueta: 'Ver QR', icono: QrCode, onElegir: () => void abrirQr(e) },
    ];
    if (e.estado !== 'dado_de_baja')
      acciones.push({ etiqueta: 'Asignar', icono: UserPlus, onElegir: () => setAsignando(e) });
    if (e.asignado_a)
      acciones.push({ etiqueta: 'Devolver', icono: Undo2, onElegir: pedir('devolver') });
    if (e.estado !== 'en_mantenimiento' && e.estado !== 'dado_de_baja')
      acciones.push({
        etiqueta: 'Enviar a mantenimiento',
        icono: Wrench,
        onElegir: pedir('mantenimiento'),
      });
    if (e.estado === 'en_mantenimiento')
      acciones.push({
        etiqueta: 'Marcar disponible',
        icono: CircleCheck,
        onElegir: pedir('disponible'),
      });
    if (e.estado !== 'asignado' && e.estado !== 'dado_de_baja')
      acciones.push({
        etiqueta: 'Dar de baja',
        icono: CircleX,
        peligro: true,
        onElegir: pedir('baja'),
      });
    return acciones;
  };

  const columnas: Columna<Equipo>[] = [
    {
      clave: 'sel',
      encabezado: '',
      renderizar: (e) => (
        <input
          type="checkbox"
          aria-label={`Seleccionar ${e.codigo}`}
          checked={!!seleccion[e.id]}
          onChange={(ev) =>
            setSeleccion((actual) => {
              const siguiente = { ...actual };
              if (ev.target.checked) {
                siguiente[e.id] = { id: e.id, codigo: e.codigo };
              } else {
                delete siguiente[e.id];
              }
              return siguiente;
            })
          }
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
      fija: true,
      renderizar: (e) => <MenuAcciones nombre={e.codigo} acciones={accionesDe(e)} />,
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
              onChange={(e) => setBusqueda(e.target.value)}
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
          <div
            key={claveTabla}
            className={`transition-opacity duration-300 ${
              isFetching ? 'opacity-50' : 'opacity-100'
            } ${animarEntrada ? 'entrar-pagina' : ''}`}
          >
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
          </div>
        )}

        {!isLoading && !error && (
          <div className="mt-4 flex flex-col gap-3 border-t border-borde pt-4 sm:flex-row sm:items-center sm:justify-between">
            <p
              aria-live="polite"
              className="flex items-center gap-2 text-[14px] text-texto-secundario"
            >
              {isFetching && (
                <span
                  className="h-3.5 w-3.5 animate-spin rounded-full border-2 border-borde border-t-primario"
                  aria-hidden
                />
              )}
              Página {paginaActual} de {totalPaginas} ({total} {total === 1 ? 'equipo' : 'equipos'})
            </p>
            {totalPaginas > 1 && (
              <Paginacion
                pagina={paginaActual}
                totalPaginas={totalPaginas}
                onCambiar={setPagina}
                cargando={isFetching}
              />
            )}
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

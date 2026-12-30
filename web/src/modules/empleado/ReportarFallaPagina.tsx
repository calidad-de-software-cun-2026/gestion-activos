// Reporte de una falla por el empleado en la web. Capa: módulo empleado (RF-05).
// En la web no hay escáner: el empleado elige el equipo de su lista.
import { useMemo, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import { usePerfil } from '../../shared/layout/usePerfil';
import { Card } from '../../shared/ui/card';
import { Button } from '../../shared/ui/button';
import { Label } from '../../shared/ui/label';
import { Select } from '../../shared/ui/select';
import { Textarea } from '../../shared/ui/textarea';
import { Pestanas } from '../../shared/ui/pestanas';
import { EstadoVacio } from '../../shared/ui/vacio';
import { useToast } from '../../shared/ui/toast';
import type { PrioridadTicket } from '../tickets/tickets.api';
import { useCrearTicket, useMisEquipos } from './useEmpleado';
import {
  equiposReportables,
  MAX_DESCRIPCION,
  MIN_DESCRIPCION,
  validarReporte,
} from './empleado.reglas';

/** Ruta /empleado/reportar. `?equipo=<id>` cuando viene de "Mis equipos". */
export function ReportarFallaPagina() {
  const perfil = usePerfil();
  const navigate = useNavigate();
  const toast = useToast();
  const [params] = useSearchParams();
  const { data: equipos = [], isLoading } = useMisEquipos(perfil.id);
  const crear = useCrearTicket();

  const [equipoId, setEquipoId] = useState(params.get('equipo') ?? '');
  const [descripcion, setDescripcion] = useState('');
  const [prioridad, setPrioridad] = useState<PrioridadTicket>('media');
  const [error, setError] = useState('');

  const opciones = useMemo(() => equiposReportables(equipos), [equipos]);
  const largo = descripcion.trim().length;
  const equipoValido = opciones.some((e) => e.id === equipoId);
  const valido = equipoValido && validarReporte(equipoId, descripcion) === null;

  // Si el `?equipo=` de la URL no es un equipo reportable, se muestra el aviso
  // y el selector vuelve a la opción vacía (sin modificar el estado).
  const avisoEquipo =
    !isLoading && equipoId !== '' && !equipoValido
      ? 'El equipo indicado ya no está disponible para reportar.'
      : '';

  const enviar = async (ev: React.FormEvent) => {
    ev.preventDefault();
    const fallo = !opciones.some((e) => e.id === equipoId)
      ? 'Elige un equipo válido para reportar'
      : validarReporte(equipoId, descripcion);
    if (fallo) return setError(fallo);
    setError('');
    try {
      const { id } = await crear.mutateAsync({
        equipo_id: equipoId,
        creado_por: perfil.id,
        descripcion,
        prioridad,
      });
      toast.notificarExito('Reporte enviado. El administrador ya lo puede ver.');
      navigate(`/empleado/tickets/${id}`);
    } catch (e) {
      setError(e instanceof Error ? e.message : 'No se pudo enviar el reporte');
    }
  };

  return (
    <div className="mx-auto max-w-[640px] space-y-6">
      <Link
        to="/empleado/equipos"
        className="inline-flex items-center gap-1 text-[14px] text-texto-secundario hover:text-texto"
      >
        <ArrowLeft size={16} /> Mis equipos
      </Link>
      <div>
        <h1 className="text-[28px] font-semibold text-texto">Reportar falla</h1>
        <p className="mt-1 text-[14px] text-texto-secundario">
          Cuéntanos qué pasa con el equipo. El administrador lo verá al instante.
        </p>
      </div>
      {!isLoading && opciones.length === 0 ? (
        <EstadoVacio
          titulo="No tienes equipos para reportar"
          descripcion="Solo se reportan fallas de los equipos que tienes asignados."
        />
      ) : (
        <Card className="p-6">
          <form className="space-y-5" onSubmit={enviar} noValidate>
            <div>
              <Label htmlFor="equipo-reporte">Equipo</Label>
              <Select
                id="equipo-reporte"
                value={equipoValido ? equipoId : ''}
                onChange={(e) => {
                  setEquipoId(e.target.value);
                  setError('');
                }}
              >
                <option value="">Elige el equipo que falla</option>
                {opciones.map((e) => (
                  <option key={e.id} value={e.id}>
                    {e.codigo} · {[e.tipo, e.marca, e.modelo].filter(Boolean).join(' ')}
                  </option>
                ))}
              </Select>
            </div>
            <div>
              <Label htmlFor="descripcion-reporte">¿Qué pasa?</Label>
              <Textarea
                id="descripcion-reporte"
                rows={5}
                maxLength={MAX_DESCRIPCION}
                placeholder="Ej.: la pantalla parpadea y se apaga después de unos minutos"
                value={descripcion}
                onChange={(e) => setDescripcion(e.target.value)}
              />
              <p
                className={`mt-1 text-right text-[12px] ${largo > 0 && largo < MIN_DESCRIPCION ? 'text-error' : 'text-texto-secundario'}`}
              >
                {largo < MIN_DESCRIPCION
                  ? `Mínimo ${MIN_DESCRIPCION} caracteres (${largo})`
                  : `${largo}/${MAX_DESCRIPCION}`}
              </p>
            </div>
            <div>
              <p className="mb-1 text-[14px] font-medium text-texto">Prioridad</p>
              <Pestanas
                etiqueta="Prioridad"
                valor={prioridad}
                onCambiar={setPrioridad}
                opciones={[
                  { valor: 'baja', etiqueta: 'Baja' },
                  { valor: 'media', etiqueta: 'Media' },
                  { valor: 'alta', etiqueta: 'Alta' },
                ]}
              />
            </div>
            {error || avisoEquipo ? (
              <p className="text-[14px] text-error">{error || avisoEquipo}</p>
            ) : null}
            <Button type="submit" className="w-full" disabled={!valido || crear.isPending}>
              {crear.isPending ? 'Enviando...' : 'Enviar reporte'}
            </Button>
          </form>
        </Card>
      )}
    </div>
  );
}

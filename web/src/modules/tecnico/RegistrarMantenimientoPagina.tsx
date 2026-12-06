// Registro de un mantenimiento por el técnico en la web. Capa: módulo tecnico (RF-09).
// En la web no hay escáner: el técnico busca el equipo por código o lo elige de la lista.
import { useMemo, useState } from 'react';
import { Link, useNavigate, useSearchParams } from 'react-router-dom';
import { ArrowLeft } from 'lucide-react';
import { usePerfil } from '../../shared/layout/usePerfil';
import { Card } from '../../shared/ui/card';
import { Button } from '../../shared/ui/button';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import { Select } from '../../shared/ui/select';
import { Textarea } from '../../shared/ui/textarea';
import { Pestanas } from '../../shared/ui/pestanas';
import { useToast } from '../../shared/ui/toast';
import { useEquipos } from '../equipos/useEquipos';
import { useRegistrarMantenimiento } from '../mantenimientos/useMantenimientos';
import { fechaLocalHoy, validarMantenimiento } from '../mantenimientos/mantenimientos.reglas';
import type { TipoMantenimiento } from '../mantenimientos/mantenimientos.api';

/** Ruta /tecnico/mantenimientos/nuevo. `?equipo=<id>&tipo=correctivo` cuando viene de un ticket. */
export function RegistrarMantenimientoPagina() {
  const perfil = usePerfil();
  const navigate = useNavigate();
  const toast = useToast();
  const [params] = useSearchParams();
  const { data: equipos = [] } = useEquipos();
  const registrar = useRegistrarMantenimiento();
  const hoy = fechaLocalHoy();

  const [busqueda, setBusqueda] = useState('');
  const [equipoId, setEquipoId] = useState(params.get('equipo') ?? '');
  const [tipo, setTipo] = useState<TipoMantenimiento>(
    params.get('tipo') === 'correctivo' ? 'correctivo' : 'preventivo',
  );
  const [fecha, setFecha] = useState(hoy);
  const [observaciones, setObservaciones] = useState('');
  const [error, setError] = useState('');

  // Los equipos dados de baja no reciben mantenimientos (lo exige la BD).
  const opciones = useMemo(() => {
    const texto = busqueda.trim().toLowerCase();
    return equipos
      .filter((e) => e.estado !== 'dado_de_baja')
      .filter(
        (e) =>
          !texto ||
          [e.codigo, e.tipo, e.marca, e.modelo].some((c) => c?.toLowerCase().includes(texto)),
      )
      .sort((a, b) => a.codigo.localeCompare(b.codigo));
  }, [equipos, busqueda]);

  const guardar = async (ev: React.FormEvent) => {
    ev.preventDefault();
    const fallo = !equipoId
      ? 'Elige el equipo'
      : validarMantenimiento({ tecnicoId: perfil.id, fecha, observaciones, hoy });
    if (fallo) return setError(fallo);
    setError('');
    try {
      await registrar.mutateAsync({
        equipo_id: equipoId,
        tecnico_id: perfil.id,
        tipo,
        fecha,
        observaciones: observaciones.trim() || null,
      });
      toast.notificarExito('Mantenimiento registrado');
      navigate('/tecnico/mantenimientos');
    } catch (e) {
      setError(e instanceof Error ? e.message : 'No se pudo registrar el mantenimiento');
    }
  };

  return (
    <div className="mx-auto max-w-[640px] space-y-6">
      <Link
        to="/tecnico/mantenimientos"
        className="inline-flex items-center gap-1 text-[14px] text-texto-secundario hover:text-texto"
      >
        <ArrowLeft size={16} /> Mis mantenimientos
      </Link>
      <div>
        <h1 className="text-[28px] font-semibold text-texto">Registrar mantenimiento</h1>
        <p className="mt-1 text-[14px] text-texto-secundario">Queda registrado a tu nombre.</p>
      </div>
      <Card className="p-6">
        <form className="space-y-5" onSubmit={guardar} noValidate>
          <div>
            <Label htmlFor="buscar-equipo">Equipo</Label>
            <Input
              id="buscar-equipo"
              placeholder="Busca por código, tipo o marca (ej. EQ-0001)"
              value={busqueda}
              onChange={(e) => setBusqueda(e.target.value)}
            />
            <Select
              aria-label="Equipo"
              className="mt-2"
              value={equipoId}
              onChange={(e) => setEquipoId(e.target.value)}
            >
              <option value="">Elige un equipo ({opciones.length})</option>
              {opciones.map((e) => (
                <option key={e.id} value={e.id}>
                  {e.codigo} · {[e.tipo, e.marca, e.modelo].filter(Boolean).join(' ')}
                </option>
              ))}
            </Select>
          </div>
          <div>
            <p className="mb-1 text-[14px] font-medium text-texto">Tipo</p>
            <Pestanas
              etiqueta="Tipo de mantenimiento"
              valor={tipo}
              onCambiar={setTipo}
              opciones={[
                { valor: 'preventivo', etiqueta: 'Preventivo' },
                { valor: 'correctivo', etiqueta: 'Correctivo' },
              ]}
            />
          </div>
          <div className="max-w-[220px]">
            <Label htmlFor="fecha-mant">Fecha</Label>
            <Input
              id="fecha-mant"
              type="date"
              max={hoy}
              value={fecha}
              onChange={(e) => setFecha(e.target.value)}
            />
          </div>
          <div>
            <Label htmlFor="obs-mant">Observaciones (opcional)</Label>
            <Textarea
              id="obs-mant"
              rows={4}
              maxLength={1000}
              value={observaciones}
              onChange={(e) => setObservaciones(e.target.value)}
            />
            <p className="mt-1 text-right text-[12px] text-texto-secundario">
              {observaciones.length}/1000
            </p>
          </div>
          {error ? <p className="text-[14px] text-error">{error}</p> : null}
          <Button type="submit" className="w-full" disabled={registrar.isPending}>
            {registrar.isPending ? 'Guardando...' : 'Guardar'}
          </Button>
        </form>
      </Card>
    </div>
  );
}

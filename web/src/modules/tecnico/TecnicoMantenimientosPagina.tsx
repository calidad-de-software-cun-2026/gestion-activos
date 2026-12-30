// Mantenimientos del técnico en la web. Capa: módulo tecnico (RF-09).
import { Link } from 'react-router-dom';
import { History, Wrench } from 'lucide-react';
import { usePerfil } from '../../shared/layout/usePerfil';
import { Card } from '../../shared/ui/card';
import { Badge } from '../../shared/ui/badge';
import { Skeleton } from '../../shared/ui/skeleton';
import { EstadoVacio } from '../../shared/ui/vacio';
import { MenuAcciones } from '../../shared/ui/menuAcciones';
import { fechaHistorial } from '../mantenimientos/mantenimientos.reglas';
import { useMisMantenimientos } from './useTecnico';

/** Ruta /tecnico/mantenimientos: los que registró en los últimos 30 días. */
export function TecnicoMantenimientosPagina() {
  const perfil = usePerfil();
  const { data: lista = [], isLoading, error } = useMisMantenimientos(perfil.id);

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-[28px] font-semibold text-texto">Mis mantenimientos</h1>
          <p className="mt-1 text-[14px] text-texto-secundario">
            Los que registraste en los últimos 30 días.
          </p>
        </div>
        <Link
          to="/tecnico/mantenimientos/nuevo"
          className="inline-flex items-center gap-2 rounded-control border border-primario bg-primario px-4 py-2 text-[14px] font-medium text-white transition-colors hover:bg-primario-hover"
        >
          <Wrench size={16} /> Registrar mantenimiento
        </Link>
      </div>
      {isLoading ? (
        <Skeleton className="h-40 w-full" />
      ) : error ? (
        <p className="text-[14px] text-error">
          {error instanceof Error ? error.message : 'No se pudieron cargar tus mantenimientos'}
        </p>
      ) : lista.length === 0 ? (
        <EstadoVacio
          titulo="No has registrado mantenimientos en los últimos 30 días"
          descripcion="Usa “Registrar mantenimiento” después de revisar o arreglar un equipo."
        />
      ) : (
        <div className="grid gap-3 xl:grid-cols-2">
          {lista.map((m) => (
            <Card key={m.id} className="p-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div className="flex items-baseline gap-2">
                  <span className="text-[15px] font-semibold">{m.equipo?.codigo ?? 'Equipo'}</span>
                  <span className="text-[13px] text-texto-secundario">{m.equipo?.tipo}</span>
                </div>
                <div className="-mr-2 -mt-2 flex items-center gap-1">
                  <Badge tono={m.tipo === 'preventivo' ? 'exito' : 'neutral'}>
                    {m.tipo === 'preventivo' ? 'Preventivo' : 'Correctivo'}
                  </Badge>
                  <MenuAcciones
                    nombre={`el mantenimiento de ${m.equipo?.codigo ?? 'equipo'}`}
                    acciones={[
                      {
                        etiqueta: 'Historial del equipo',
                        icono: History,
                        to: `/tecnico/equipos/${m.equipo_id}/historial`,
                      },
                      {
                        etiqueta: 'Registrar mantenimiento',
                        icono: Wrench,
                        to: `/tecnico/mantenimientos/nuevo?equipo=${m.equipo_id}`,
                      },
                    ]}
                  />
                </div>
              </div>
              <p className="mt-1 text-[12px] text-texto-secundario">
                {fechaHistorial(m.fecha, 'mantenimiento')}
              </p>
              {m.observaciones ? (
                <p className="mt-2 line-clamp-2 text-[14px] text-texto">{m.observaciones}</p>
              ) : null}
            </Card>
          ))}
        </div>
      )}
    </div>
  );
}

// Equipos del empleado en la web. Capa: módulo empleado (RF-04, RF-05, RF-10).
import { Link } from 'react-router-dom';
import { History, MapPin, MessageSquareWarning } from 'lucide-react';
import { usePerfil } from '../../shared/layout/usePerfil';
import { Card } from '../../shared/ui/card';
import { EtiquetaEstado } from '../../shared/ui/badge';
import { Skeleton } from '../../shared/ui/skeleton';
import { EstadoVacio } from '../../shared/ui/vacio';
import { MenuAcciones, type AccionMenu } from '../../shared/ui/menuAcciones';
import type { Equipo } from '../equipos/equipos.api';
import { useMisEquipos } from './useEmpleado';

function accionesDe(e: Equipo): AccionMenu[] {
  const historial: AccionMenu = {
    etiqueta: 'Historial',
    icono: History,
    to: `/empleado/equipos/${e.id}/historial`,
  };
  if (e.estado === 'dado_de_baja') return [historial];
  return [
    {
      etiqueta: 'Reportar falla',
      icono: MessageSquareWarning,
      to: `/empleado/reportar?equipo=${e.id}`,
    },
    historial,
  ];
}

/** Ruta /empleado/equipos. */
export function EmpleadoEquiposPagina() {
  const perfil = usePerfil();
  const { data: equipos = [], isLoading, error } = useMisEquipos(perfil.id);

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-[28px] font-semibold text-texto">
          Hola, {perfil.nombre.split(' ')[0]}
        </h1>
        <p className="mt-1 text-[14px] text-texto-secundario">
          Estos son los equipos a tu cargo. Si alguno falla, repórtalo aquí.
        </p>
      </div>
      {isLoading ? (
        <div className="grid gap-4 md:grid-cols-2">
          <Skeleton className="h-40" />
          <Skeleton className="h-40" />
        </div>
      ) : error ? (
        <p className="text-[14px] text-error">
          {error instanceof Error ? error.message : 'No se pudieron cargar tus equipos'}
        </p>
      ) : equipos.length === 0 ? (
        <EstadoVacio
          titulo="No tienes equipos asignados"
          descripcion="Cuando el administrador te asigne uno, aparecerá aquí."
        />
      ) : (
        <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
          {equipos.map((e) => (
            <Card key={e.id} className="flex flex-col p-5">
              <div className="flex items-start justify-between gap-2">
                <div>
                  <div className="text-[18px] font-semibold text-texto">{e.codigo}</div>
                  <div className="text-[14px] text-texto-secundario">
                    {[e.tipo, e.marca, e.modelo].filter(Boolean).join(' · ')}
                  </div>
                </div>
                <div className="-mr-2 -mt-2 flex shrink-0 items-center gap-1">
                  <EtiquetaEstado estado={e.estado} />
                  <MenuAcciones nombre={e.codigo} acciones={accionesDe(e)} />
                </div>
              </div>
              {e.ubicacion ? (
                <div className="mt-3 flex items-center gap-1 text-[13px] text-texto-secundario">
                  <MapPin size={14} /> {e.ubicacion}
                </div>
              ) : null}
              {e.estado !== 'dado_de_baja' ? (
                <div className="mt-auto pt-4">
                  <Link
                    to={`/empleado/reportar?equipo=${e.id}`}
                    className="inline-flex items-center gap-2 rounded-control border border-primario bg-primario px-3 py-2 text-[14px] font-medium text-white transition-colors hover:bg-primario-hover"
                  >
                    <MessageSquareWarning size={16} /> Reportar falla
                  </Link>
                </div>
              ) : null}
            </Card>
          ))}
        </div>
      )}
    </div>
  );
}

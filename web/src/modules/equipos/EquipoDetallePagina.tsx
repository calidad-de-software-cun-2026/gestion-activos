// Detalle de equipo. Capa: módulo equipos/presentación (RF-03, RF-09, RF-10).
import { useEffect, useState } from 'react';
import { useParams, Link } from 'react-router-dom';
import { Card } from '../../shared/ui/card';
import { Button } from '../../shared/ui/button';
import { BadgeEstadoEquipo } from '../../shared/ui/badge';
import { Skeleton } from '../../shared/ui/skeleton';
import { useToast } from '../../shared/ui/toast';
import { useEquipo, useQrEquipo } from './useEquipos';
import { HistorialEquipo } from '../mantenimientos/HistorialEquipo';
import { DialogoMantenimiento } from '../mantenimientos/DialogoMantenimiento';
import { obtenerMantenimiento, type Mantenimiento } from '../mantenimientos/mantenimientos.api';
import { DialogoEditarEquipo } from './DialogoEditarEquipo';

/** Detalle de equipo con QR e historial. Usada por /equipos/:id. */
export function EquipoDetallePagina() {
  const { id = '' } = useParams();
  const { data: equipo, isLoading, error } = useEquipo(id);
  const qrMut = useQrEquipo();
  const toast = useToast();
  const [qrUrl, setQrUrl] = useState<string | null>(null);

  const [editando, setEditando] = useState(false);
  const [dialogoMantenimiento, setDialogoMantenimiento] = useState(false);
  const [mantenimientoSeleccionado, setMantenimientoSeleccionado] = useState<Mantenimiento | null>(
    null,
  );

  useEffect(() => {
    if (!id) return;
    let url: string | null = null;
    let cancelado = false;
    qrMut
      .mutateAsync(id)
      .then((b) => {
        if (cancelado) return;
        url = URL.createObjectURL(b);
        setQrUrl(url);
      })
      .catch((e) => {
        if (cancelado) return;
        toast.notificarError(e instanceof Error ? e.message : 'No se pudo cargar QR');
      });
    return () => {
      cancelado = true;
      if (url) URL.revokeObjectURL(url);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [id]);

  if (isLoading)
    return (
      <div className="space-y-3">
        <Skeleton className="h-8 w-64" />
        <Skeleton className="h-64 w-full" />
      </div>
    );
  if (error || !equipo)
    return (
      <p className="text-[14px] text-error">
        {error instanceof Error ? error.message : 'Equipo no encontrado'}
      </p>
    );

  const esDadoDeBaja = equipo.estado === 'dado_de_baja';

  const editarMantenimientoClick = async (refId: string) => {
    try {
      const mant = await obtenerMantenimiento(refId);
      setMantenimientoSeleccionado(mant);
      setDialogoMantenimiento(true);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'No se pudo cargar el mantenimiento');
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <Link to="/equipos" className="text-[14px] text-texto-secundario hover:text-texto">
            ← Volver a equipos
          </Link>
          <h1 className="mt-1 text-[24px] font-semibold text-texto">{equipo.codigo}</h1>
        </div>
        <div className="flex items-center gap-3">
          <Button variante="secundario" onClick={() => setEditando(true)}>
            Editar datos
          </Button>
          <span
            title={
              esDadoDeBaja
                ? 'No se pueden registrar mantenimientos de equipos dados de baja'
                : undefined
            }
          >
            <Button
              disabled={esDadoDeBaja}
              onClick={() => {
                setMantenimientoSeleccionado(null);
                setDialogoMantenimiento(true);
              }}
            >
              Registrar mantenimiento
            </Button>
          </span>
          <BadgeEstadoEquipo estado={equipo.estado} />
        </div>
      </div>

      <div className="grid gap-6 lg:grid-cols-[1fr_320px]">
        <div className="space-y-6">
          <Card className="p-6">
            <h2 className="mb-4 text-[16px] font-semibold text-texto">Datos del equipo</h2>
            <dl className="grid grid-cols-2 gap-4 text-[14px]">
              {[
                ['Tipo', equipo.tipo],
                ['Marca', equipo.marca || '—'],
                ['Modelo', equipo.modelo || '—'],
                ['Serial', equipo.serial || '—'],
                ['Ubicación', equipo.ubicacion || '—'],
                ['Asignado a', equipo.asignado?.nombre || '—'],
                ['Observaciones', equipo.observaciones || '—'],
              ].map(([k, v]) => (
                <div key={k}>
                  <dt className="text-texto-secundario">{k}</dt>
                  <dd className="mt-1 font-medium text-texto">{v}</dd>
                </div>
              ))}
            </dl>
          </Card>

          <HistorialEquipo
            equipoId={equipo.id}
            esAdmin={true}
            onEditarMantenimiento={editarMantenimientoClick}
          />
        </div>

        <Card className="p-6">
          <h2 className="mb-4 text-[16px] font-semibold text-texto">Código QR</h2>
          {qrUrl ? (
            <img
              src={qrUrl}
              alt={`QR ${equipo.codigo}`}
              className="mx-auto h-[220px] w-[220px] rounded-control border border-borde object-contain"
            />
          ) : (
            <Skeleton className="mx-auto h-[220px] w-[220px]" />
          )}
          <div className="mt-4 flex gap-2">
            <Button
              variante="secundario"
              className="flex-1"
              disabled={!qrUrl}
              onClick={() => {
                if (!qrUrl) return;
                const a = document.createElement('a');
                a.href = qrUrl;
                a.download = `${equipo.codigo}.png`;
                a.click();
              }}
            >
              Descargar
            </Button>
            <Button
              className="flex-1"
              disabled={!qrUrl}
              onClick={() => {
                if (!qrUrl) return;
                const w = window.open('', '_blank');
                if (!w) return;
                w.document.write(
                  `<!doctype html><html><head><title>${equipo.codigo}</title><style>@page{size:5cm 5cm;margin:0}body{margin:0;display:flex;align-items:center;justify-content:center;height:100vh}img{width:4.6cm;height:4.6cm;object-fit:contain}</style></head><body><img src="${qrUrl}" onload="window.print();window.close()" /></body></html>`,
                );
                w.document.close();
              }}
            >
              Imprimir
            </Button>
          </div>
        </Card>
      </div>

      <DialogoEditarEquipo
        key={`${equipo.id}-${editando}`}
        equipo={editando ? equipo : null}
        onCerrar={() => setEditando(false)}
      />

      <DialogoMantenimiento
        key={`${mantenimientoSeleccionado?.id ?? 'nuevo'}-${dialogoMantenimiento}`}
        abierto={dialogoMantenimiento}
        onCerrar={() => setDialogoMantenimiento(false)}
        equipoId={equipo.id}
        mantenimiento={mantenimientoSeleccionado}
      />
    </div>
  );
}

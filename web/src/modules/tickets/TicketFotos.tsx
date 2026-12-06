// Fotos de evidencia de un ticket. Capa: módulo tickets/presentación (RF-07, RNF-SEG-03).
import { useRef, useState } from 'react';
import { ImagePlus } from 'lucide-react';
import { useFotosTicket } from './useTickets';
import { useSubirFoto } from '../tecnico/useTecnico';
import { MAX_FOTOS, TIPOS_FOTO, validarFoto } from '../tecnico/tecnico.reglas';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { useToast } from '../../shared/ui/toast';

/**
 * Miniaturas con visor ampliado.
 * - Admin: dentro de su tarjeta de detalle (`separado`). Sin `separado` trae su propia tarjeta.
 * - Técnico: `puedeSubir` mientras atiende el ticket.
 * - Empleado: solo mira.
 */
export function TicketFotos({
  ticketId,
  puedeSubir = false,
  separado = true,
}: {
  ticketId: string;
  puedeSubir?: boolean;
  separado?: boolean;
}) {
  const { data: fotos = [] } = useFotosTicket(ticketId);
  const subir = useSubirFoto(ticketId);
  const toast = useToast();
  const entrada = useRef<HTMLInputElement>(null);
  const [fotoGrande, setFotoGrande] = useState<string | null>(null);
  if (fotos.length === 0 && !puedeSubir) return null;

  const alElegir = async (archivo: File | undefined) => {
    if (!archivo) return;
    const error = validarFoto(archivo, fotos.length);
    if (error) return toast.notificarError(error);
    try {
      await subir.mutateAsync(archivo);
      toast.notificarExito('Foto agregada');
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'No se pudo subir la foto');
    } finally {
      if (entrada.current) entrada.current.value = '';
    }
  };

  const Contenedor = separado ? 'div' : Card;
  return (
    <Contenedor className={separado ? 'mt-6 border-t border-borde pt-4' : 'p-6'}>
      <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
        <h3 className="text-[14px] font-medium text-texto">
          Fotos adjuntas{puedeSubir ? ` (${fotos.length} de ${MAX_FOTOS})` : ''}
        </h3>
        {puedeSubir && fotos.length < MAX_FOTOS ? (
          <>
            <input
              ref={entrada}
              type="file"
              accept={TIPOS_FOTO.join(',')}
              capture="environment"
              className="hidden"
              aria-label="Elegir foto"
              onChange={(e) => alElegir(e.target.files?.[0])}
            />
            <Button
              type="button"
              variante="secundario"
              disabled={subir.isPending}
              onClick={() => entrada.current?.click()}
            >
              <ImagePlus size={16} /> {subir.isPending ? 'Subiendo...' : 'Agregar foto'}
            </Button>
          </>
        ) : null}
      </div>
      {fotos.length === 0 ? (
        <p className="text-[14px] text-texto-secundario">
          Aún no hay fotos. Puedes agregar hasta {MAX_FOTOS} (JPG o PNG, máximo 5 MB).
        </p>
      ) : (
        <div className="flex flex-wrap gap-3">
          {fotos.map((f) => (
            <button key={f.id} type="button" onClick={() => setFotoGrande(f.url)}>
              <img
                src={f.url}
                alt="Evidencia del técnico"
                className="h-20 w-20 rounded-control border border-borde object-cover transition-opacity hover:opacity-90"
              />
            </button>
          ))}
        </div>
      )}
      {fotoGrande ? (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-4"
          onClick={() => setFotoGrande(null)}
        >
          <img
            src={fotoGrande}
            alt="Evidencia ampliada"
            className="max-h-[90vh] max-w-[90vw] rounded-tarjeta object-contain"
          />
        </div>
      ) : null}
    </Contenedor>
  );
}

// Vista del QR de un equipo con descarga e impresión. Capa: módulo equipos (RF-04).
import { Button } from '../../shared/ui/button';
import { Dialogo } from '../../shared/ui/dialogo';
import { useToast } from '../../shared/ui/toast';
import { imprimirQr } from './impresionQr';
import type { Equipo } from './equipos.api';

/** Muestra el PNG del QR (URL de objeto que libera al cerrar). Usada por EquiposPagina. */
export function DialogoQrEquipo({
  qr,
  onCerrar,
}: {
  qr: { equipo: Equipo; url: string } | null;
  onCerrar: () => void;
}) {
  const toast = useToast();
  const cerrar = () => {
    if (qr) URL.revokeObjectURL(qr.url);
    onCerrar();
  };

  return (
    <Dialogo abierto={!!qr} titulo={qr ? `QR ${qr.equipo.codigo}` : 'QR'} onCerrar={cerrar}>
      {qr ? (
        <div className="flex flex-col items-center gap-4">
          <img
            src={qr.url}
            alt={`QR ${qr.equipo.codigo}`}
            className="h-[280px] w-[280px] rounded-control border border-borde bg-white object-contain"
          />
          <div className="text-[14px] text-texto-secundario">
            {qr.equipo.tipo}
            {qr.equipo.marca ? ` · ${qr.equipo.marca}` : ''}
          </div>
          <div className="flex gap-2">
            <Button
              variante="secundario"
              onClick={() => {
                const a = document.createElement('a');
                a.href = qr.url;
                a.download = `${qr.equipo.codigo}.png`;
                a.click();
              }}
            >
              Descargar PNG
            </Button>
            <Button
              onClick={() => {
                if (!imprimirQr(qr.url, qr.equipo.codigo))
                  toast.notificarError('Permite las ventanas emergentes para imprimir');
              }}
            >
              Imprimir
            </Button>
          </div>
        </div>
      ) : null}
    </Dialogo>
  );
}

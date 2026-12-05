// Diálogo de confirmación. Capa: shared/ui.
import { Button } from './button';
import { Dialogo } from './dialogo';

/** Diálogo de confirmación para acciones destructivas. */
export function BotonConfirmar({
  titulo,
  mensaje,
  abierto,
  onCerrar,
  onConfirmar,
  cargando,
  peligro = true,
}: {
  titulo: string;
  mensaje: string;
  abierto: boolean;
  onCerrar: () => void;
  onConfirmar: () => void;
  cargando?: boolean;
  peligro?: boolean;
}) {
  return (
    <Dialogo abierto={abierto} titulo={titulo} onCerrar={onCerrar}>
      <div>
        <p className="text-[14px] text-texto-secundario">{mensaje}</p>
        <div className="mt-5 flex justify-end gap-2">
          <Button variante="secundario" onClick={onCerrar}>
            Cancelar
          </Button>
          <Button
            variante={peligro ? 'peligro' : 'primario'}
            onClick={onConfirmar}
            disabled={cargando}
          >
            Confirmar
          </Button>
        </div>
      </div>
    </Dialogo>
  );
}

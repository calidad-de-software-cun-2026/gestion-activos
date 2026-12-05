// Diálogo modal accesible simple. Capa: shared/ui.
import { useEffect, type ReactNode } from 'react';

/** Modal centrado. Usado por formularios y confirmaciones. */
export function Dialogo({
  abierto,
  titulo,
  onCerrar,
  children,
}: {
  abierto: boolean;
  titulo: string;
  onCerrar: () => void;
  children: ReactNode;
}) {
  useEffect(() => {
    if (!abierto) return;
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onCerrar();
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [abierto, onCerrar]);
  if (!abierto) return null;
  return (
    <div
      className="fixed inset-0 z-40 flex items-center justify-center bg-black/20 p-4 no-imprimir"
      onMouseDown={onCerrar}
    >
      <div
        role="dialog"
        aria-modal="true"
        aria-label={titulo}
        className="w-full max-w-[560px] rounded-tarjeta border border-borde bg-superficie p-6 shadow-lg"
        onMouseDown={(e) => e.stopPropagation()}
      >
        <div className="mb-4 flex items-center justify-between gap-4">
          <h2 className="text-[20px] font-semibold text-texto">{titulo}</h2>
          <button
            className="text-texto-secundario hover:text-texto"
            onClick={onCerrar}
            aria-label="Cerrar"
          >
            ✕
          </button>
        </div>
        {children}
      </div>
    </div>
  );
}

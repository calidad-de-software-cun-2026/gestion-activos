// Select reutilizable. Capa: shared/ui.
import type { SelectHTMLAttributes } from 'react';

/** Select con estilo del sistema. Usado por formularios. */
export function Select({ className = '', ...props }: SelectHTMLAttributes<HTMLSelectElement>) {
  return (
    <select
      className={`w-full rounded-control border border-borde bg-superficie px-3 py-2 text-[14px] text-texto outline-none transition-[border-color] duration-[180ms] ease-out focus:border-primario disabled:bg-fondo-pagina ${className}`}
      {...props}
    />
  );
}

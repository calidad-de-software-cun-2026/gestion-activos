// Campo de entrada reutilizable. Capa: shared/ui.
import type { InputHTMLAttributes } from 'react';

/** Input con estilo del sistema. Usado por formularios. */
export function Input({ className = '', ...props }: InputHTMLAttributes<HTMLInputElement>) {
  return (
    <input
      className={`w-full rounded-control border border-borde bg-superficie px-3 py-2 text-[14px] text-texto outline-none transition-[border-color] duration-[180ms] ease-out focus:border-primario disabled:bg-fondo-pagina ${className}`}
      {...props}
    />
  );
}

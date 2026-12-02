// Campo de entrada reutilizable.
// Capa: shared/ui; usado por formularios.

import type { InputHTMLAttributes } from 'react';

/** Renderiza input con estilo del sistema. Usado por Login y futuros formularios. */
export function Input({ className = '', ...props }: InputHTMLAttributes<HTMLInputElement>) {
  return (
    <input
      className={`w-full rounded-[var(--radio-control)] border border-[var(--borde)] bg-[var(--superficie)] px-3 py-2 text-[length:var(--tamano-14)] text-[var(--texto)] outline-none transition-[border-color] duration-[var(--transicion-duracion)] ease-out focus:border-[var(--primario)] ${className}`}
      {...props}
    />
  );
}

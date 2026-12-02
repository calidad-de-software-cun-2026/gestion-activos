// Contenedor tipo tarjeta.
// Capa: shared/ui; usado por login y bloques de contenido.

import type { HTMLAttributes } from 'react';

/** Renderiza una tarjeta con borde. Usada por pantallas de auth/contenido. */
export function Card({ className = '', ...props }: HTMLAttributes<HTMLDivElement>) {
  return (
    <div
      className={`rounded-[var(--radio-tarjeta)] border border-[var(--borde)] bg-[var(--superficie)] ${className}`}
      {...props}
    />
  );
}

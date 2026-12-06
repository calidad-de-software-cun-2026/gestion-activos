// Contenedor tarjeta. Capa: shared/ui.
import type { HTMLAttributes } from 'react';

/** Tarjeta de superficie con borde y radio estándar. */
export function Card({ className = '', ...props }: HTMLAttributes<HTMLDivElement>) {
  return (
    <div
      className={`rounded-tarjeta border border-borde bg-superficie shadow-[0_1px_2px_rgba(17,24,39,0.04)] ${className}`}
      {...props}
    />
  );
}

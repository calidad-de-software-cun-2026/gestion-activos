// Contenedor tarjeta. Capa: shared/ui.
import type { HTMLAttributes } from 'react';

/** Tarjeta de superficie con borde y radio estándar. */
export function Card({ className = '', ...props }: HTMLAttributes<HTMLDivElement>) {
  return (
    <div className={`rounded-tarjeta border border-borde bg-superficie ${className}`} {...props} />
  );
}

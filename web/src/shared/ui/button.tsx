// Botón reutilizable. Capa: shared/ui.
import type { ButtonHTMLAttributes } from 'react';

type Variante = 'primario' | 'secundario' | 'peligro';

/** Botón con variantes del sistema de diseño. Usado por formularios y acciones. */
export function Button({
  variante = 'primario',
  className = '',
  ...props
}: ButtonHTMLAttributes<HTMLButtonElement> & { variante?: Variante }) {
  const base =
    'inline-flex items-center justify-center gap-2 rounded-control px-4 py-2 text-[14px] font-medium transition-[background-color,border-color,color] duration-[180ms] ease-out disabled:cursor-not-allowed disabled:opacity-60';
  const estilos: Record<Variante, string> = {
    primario: 'border border-primario bg-primario text-white hover:bg-primario-hover',
    secundario: 'border border-borde bg-superficie text-texto hover:bg-hover-fila',
    peligro: 'border border-error bg-superficie text-error hover:bg-[#fef2f2]',
  };
  return <button className={`${base} ${estilos[variante]} ${className}`} {...props} />;
}

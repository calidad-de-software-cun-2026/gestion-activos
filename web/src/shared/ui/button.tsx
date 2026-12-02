// Botón reutilizable.
// Capa: shared/ui; usado por pantallas y layout.

import type { ButtonHTMLAttributes } from 'react';

type Variante = 'primario' | 'secundario';

/** Renderiza un botón con variantes del sistema. Usado en formularios y acciones. */
export function Button({
  variante = 'primario',
  className = '',
  ...props
}: ButtonHTMLAttributes<HTMLButtonElement> & { variante?: Variante }) {
  const base =
    'inline-flex items-center justify-center rounded-[var(--radio-control)] px-4 py-2 text-[length:var(--tamano-14)] font-[var(--peso-medio)] transition-[background-color,border-color,color] duration-[var(--transicion-duracion)] ease-out disabled:opacity-60 disabled:cursor-not-allowed';
  const estilos =
    variante === 'primario'
      ? 'bg-[var(--primario)] text-white hover:bg-[var(--primario-hover)] border border-[var(--primario)]'
      : 'bg-[var(--superficie)] text-[var(--texto)] hover:bg-[var(--hover-fila)] border border-[var(--borde)]';

  return <button className={`${base} ${estilos} ${className}`} {...props} />;
}

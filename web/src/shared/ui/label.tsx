// Etiqueta de formulario reutilizable.
// Capa: shared/ui; usada por campos de formulario.

import type { LabelHTMLAttributes } from 'react';

/** Renderiza label con estilo del sistema. Usada por inputs de formularios. */
export function Label({ className = '', ...props }: LabelHTMLAttributes<HTMLLabelElement>) {
  return (
    <label
      className={`mb-1 block text-[length:var(--tamano-14)] font-[var(--peso-medio)] text-[var(--texto)] ${className}`}
      {...props}
    />
  );
}

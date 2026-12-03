// Etiqueta de campo. Capa: shared/ui.
import type { LabelHTMLAttributes } from 'react';

/** Label estándar de formularios. */
export function Label({ className = '', ...props }: LabelHTMLAttributes<HTMLLabelElement>) {
  return (
    <label className={`mb-1 block text-[14px] font-medium text-texto ${className}`} {...props} />
  );
}

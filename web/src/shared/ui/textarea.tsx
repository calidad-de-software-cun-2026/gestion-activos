// Área de texto. Capa: shared/ui.
import type { TextareaHTMLAttributes } from 'react';

/** Textarea con el mismo estilo que Input. Usada por formularios largos. */
export function Textarea({
  className = '',
  ...props
}: TextareaHTMLAttributes<HTMLTextAreaElement>) {
  return (
    <textarea
      className={`w-full rounded-control border border-borde bg-superficie px-3 py-2 text-[14px] leading-relaxed text-texto outline-none transition-[border-color] duration-[180ms] ease-out focus:border-primario disabled:bg-fondo-pagina ${className}`}
      {...props}
    />
  );
}

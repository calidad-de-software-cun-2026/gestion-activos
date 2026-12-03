// Skeleton de carga. Capa: shared/ui.
/** Bloque animado de carga. */
export function Skeleton({ className = '' }: { className?: string }) {
  return <div className={`animate-pulse rounded-control bg-hover-fila ${className}`} />;
}

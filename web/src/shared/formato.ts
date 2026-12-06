// Formatos de fecha comunes. Capa: shared.

/** "5 dic 2026, 3:40 p. m." en hora local. Usada en listas y detalles de tickets. */
export function fechaHora(iso: string): string {
  return new Date(iso).toLocaleString('es-CO', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
  });
}

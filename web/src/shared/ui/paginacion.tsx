// Paginación numerada. Capa: shared/ui.
import { ChevronLeft, ChevronRight } from 'lucide-react';

/** Calcula las páginas visibles con elipsis para no romper el ancho. */
function paginasVisibles(actual: number, total: number): (number | '...')[] {
  if (total <= 7) return Array.from({ length: total }, (_, i) => i + 1);

  const numeros = new Set<number>([1, total, actual - 1, actual, actual + 1]);
  if (actual <= 4) {
    [2, 3, 4, 5].forEach((n) => numeros.add(n));
  } else if (actual >= total - 3) {
    [total - 1, total - 2, total - 3, total - 4].forEach((n) => numeros.add(n));
  }

  const ordenados = [...numeros].filter((n) => n >= 1 && n <= total).sort((a, b) => a - b);
  const resultado: (number | '...')[] = [];
  ordenados.forEach((n, i) => {
    if (i > 0 && n - ordenados[i - 1] > 1) resultado.push('...');
    resultado.push(n);
  });
  return resultado;
}

/** Paginación con números de página. Usada por listados paginados. */
export function Paginacion({
  pagina,
  totalPaginas,
  onCambiar,
  cargando = false,
}: {
  pagina: number;
  totalPaginas: number;
  onCambiar: (pagina: number) => void;
  cargando?: boolean;
}) {
  const base =
    'inline-flex h-9 min-w-9 items-center justify-center rounded-control border px-2 text-[13px] font-medium transition-[background-color,border-color,color,opacity] duration-[220ms] ease-out disabled:cursor-not-allowed disabled:opacity-40';
  const inactivo = 'border-borde bg-superficie text-texto hover:bg-hover-fila';
  const activo = 'border-primario bg-primario text-white';

  const ir = (destino: number) => {
    if (cargando || destino < 1 || destino > totalPaginas || destino === pagina) return;
    onCambiar(destino);
  };

  return (
    <nav aria-label="Paginación" className="flex items-center gap-1.5">
      <button
        type="button"
        className={`${base} ${inactivo}`}
        onClick={() => ir(pagina - 1)}
        disabled={cargando || pagina <= 1}
        aria-label="Página anterior"
      >
        <ChevronLeft size={16} aria-hidden />
      </button>

      {paginasVisibles(pagina, totalPaginas).map((n, i) =>
        n === '...' ? (
          <span
            key={`puntos-${i}`}
            className="inline-flex h-9 w-7 items-center justify-center text-[13px] text-texto-secundario"
            aria-hidden
          >
            …
          </span>
        ) : (
          <button
            key={n}
            type="button"
            className={`${base} ${n === pagina ? activo : inactivo}`}
            onClick={() => ir(n)}
            disabled={cargando}
            aria-current={n === pagina ? 'page' : undefined}
            aria-label={`Página ${n}`}
          >
            {n}
          </button>
        ),
      )}

      <button
        type="button"
        className={`${base} ${inactivo}`}
        onClick={() => ir(pagina + 1)}
        disabled={cargando || pagina >= totalPaginas}
        aria-label="Página siguiente"
      >
        <ChevronRight size={16} aria-hidden />
      </button>
    </nav>
  );
}

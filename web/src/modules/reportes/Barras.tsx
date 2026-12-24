// Resumen por estado en lista limpia (sin gráficos pesados). Capa: módulo reportes (RF-11).
import { Card } from '../../shared/ui/card';

export interface FilaBarra {
  clave: string;
  etiqueta: string;
  valor: number;
  /** Clase de Tailwind para el color del punto (ej. bg-primario). */
  color: string;
}

/** Tarjeta con filas etiqueta + conteo; lectura rápida sin barras. */
export function Barras({ titulo, filas }: { titulo: string; filas: FilaBarra[] }) {
  const total = filas.reduce((suma, f) => suma + f.valor, 0);
  return (
    <Card className="p-6">
      <div className="mb-4 flex items-baseline justify-between gap-3">
        <h2 className="text-[16px] font-semibold text-texto">{titulo}</h2>
        <span className="rounded-full bg-hover-fila px-2.5 py-1 text-[12px] font-medium text-texto-secundario tabular-nums">
          Total {total}
        </span>
      </div>
      <ul className="divide-y divide-borde/70">
        {filas.map((f) => {
          const porcentaje = total > 0 ? Math.round((f.valor / total) * 100) : 0;
          return (
            <li
              key={f.clave}
              aria-label={`${f.etiqueta}: ${f.valor}`}
              className="flex items-center justify-between gap-4 py-3 first:pt-0 last:pb-0"
            >
              <div className="flex min-w-0 items-center gap-3">
                <span
                  aria-hidden="true"
                  className={`h-2.5 w-2.5 shrink-0 rounded-full ${f.color}`}
                />
                <span className="truncate text-[14px] text-texto-secundario">{f.etiqueta}</span>
              </div>
              <div className="flex items-baseline gap-2">
                <span className="text-[15px] font-semibold text-texto tabular-nums">{f.valor}</span>
                <span className="w-9 text-right text-[12px] text-texto-secundario/80 tabular-nums">
                  {porcentaje}%
                </span>
              </div>
            </li>
          );
        })}
      </ul>
    </Card>
  );
}

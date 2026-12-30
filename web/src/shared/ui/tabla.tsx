// Tabla de datos reutilizable. Capa: shared/ui.
import type { ReactNode } from 'react';

export interface Columna<T> {
  clave: string;
  encabezado: string;
  renderizar: (fila: T) => ReactNode;
  alineacion?: 'izquierda' | 'derecha';
  /** Se oculta en celulares; su dato debe mostrarse en otra columna. */
  ocultarEnMovil?: boolean;
  /** Queda pegada al borde derecho: siempre visible aunque la tabla se desplace. */
  fija?: boolean;
}

function claseColumna<T>(c: Columna<T>) {
  return [
    c.alineacion === 'derecha' ? 'text-right' : '',
    c.ocultarEnMovil ? 'hidden sm:table-cell' : '',
    c.fija ? 'sticky right-0 w-px bg-superficie group-hover:bg-hover-fila' : '',
  ].join(' ');
}

/** Tabla de datos estándar. Usada por listados web. */
export function TablaDatos<T>({
  columnas,
  filas,
  claveFila,
  estadoVacio,
}: {
  columnas: Columna<T>[];
  filas: T[];
  claveFila: (fila: T) => string;
  estadoVacio: ReactNode;
}) {
  if (filas.length === 0) return <>{estadoVacio}</>;
  return (
    <div className="overflow-x-auto">
      <table className="w-full text-left text-[14px]">
        <thead>
          <tr className="border-b border-borde text-[12px] uppercase tracking-[0.04em] text-texto-secundario">
            {columnas.map((c) => (
              <th
                key={c.clave}
                className={`whitespace-nowrap px-3 py-3 font-medium ${claseColumna(c)}`}
              >
                <span className={c.fija ? 'sr-only sm:not-sr-only' : undefined}>
                  {c.encabezado}
                </span>
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {filas.map((fila) => (
            <tr
              key={claveFila(fila)}
              className="group border-b border-borde last:border-0 hover:bg-hover-fila"
            >
              {columnas.map((c) => (
                <td
                  key={c.clave}
                  className={`whitespace-nowrap px-3 text-texto ${c.fija ? 'py-1' : 'py-3'} ${claseColumna(c)}`}
                >
                  {c.renderizar(fila)}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

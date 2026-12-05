// Barras horizontales simples (sin librerías de gráficos). Capa: módulo reportes (RF-11).
import { Card } from '../../shared/ui/card';

export interface FilaBarra {
  clave: string;
  etiqueta: string;
  valor: number;
  /** Clase de Tailwind para el color de la barra (ej. bg-primario). */
  color: string;
}

/** Tarjeta con un título y una barra por fila; el ancho es proporcional al mayor valor. */
export function Barras({ titulo, filas }: { titulo: string; filas: FilaBarra[] }) {
  const maximo = Math.max(1, ...filas.map((f) => f.valor));
  const total = filas.reduce((suma, f) => suma + f.valor, 0);
  return (
    <Card className="p-6">
      <div className="mb-4 flex items-baseline justify-between">
        <h2 className="text-[16px] font-semibold text-texto">{titulo}</h2>
        <span className="text-[12px] text-texto-secundario">Total: {total}</span>
      </div>
      <ul className="space-y-3">
        {filas.map((f) => (
          <li key={f.clave} aria-label={`${f.etiqueta}: ${f.valor}`}>
            <div className="mb-1 flex justify-between text-[13px]">
              <span className="text-texto-secundario">{f.etiqueta}</span>
              <span className="font-medium text-texto">{f.valor}</span>
            </div>
            <div className="h-2 rounded-pildora bg-hover-fila">
              <div
                className={`h-2 rounded-pildora ${f.color}`}
                style={{ width: `${(f.valor / maximo) * 100}%` }}
              />
            </div>
          </li>
        ))}
      </ul>
    </Card>
  );
}

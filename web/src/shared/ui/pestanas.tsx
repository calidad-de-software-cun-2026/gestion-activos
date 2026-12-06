// Selector de pestañas con una píldora que se desliza a la opción elegida. Capa: shared/ui.

export interface OpcionPestana<T extends string> {
  valor: T;
  etiqueta: string;
  contador?: number;
}

/** Usado para cambiar de vista dentro de una página (p. ej. "Por atender" / "Resueltos"). */
export function Pestanas<T extends string>({
  opciones,
  valor,
  onCambiar,
  etiqueta,
}: {
  opciones: OpcionPestana<T>[];
  valor: T;
  onCambiar: (valor: T) => void;
  etiqueta: string;
}) {
  const indice = Math.max(
    0,
    opciones.findIndex((o) => o.valor === valor),
  );
  return (
    <div
      role="tablist"
      aria-label={etiqueta}
      className="relative grid w-full max-w-[520px] rounded-full border border-borde bg-superficie p-1"
      style={{ gridTemplateColumns: `repeat(${opciones.length}, minmax(0, 1fr))` }}
    >
      <span
        aria-hidden
        className="absolute bottom-1 left-1 top-1 rounded-full bg-primario-suave ring-1 ring-primario/20 transition-transform duration-300 ease-[cubic-bezier(0.22,1,0.36,1)]"
        style={{
          width: `calc((100% - 8px) / ${opciones.length})`,
          transform: `translateX(${indice * 100}%)`,
        }}
      />
      {opciones.map((o) => {
        const activa = o.valor === valor;
        return (
          <button
            key={o.valor}
            type="button"
            role="tab"
            aria-selected={activa}
            onClick={() => onCambiar(o.valor)}
            className={`relative z-10 flex items-center justify-center gap-2 truncate rounded-full px-3 py-2 text-[14px] transition-colors duration-200 ${activa ? 'font-semibold text-primario' : 'font-medium text-texto-secundario hover:text-texto'}`}
          >
            <span className="truncate">{o.etiqueta}</span>
            {o.contador ? (
              <span
                className={`rounded-full px-1.5 text-[12px] ${activa ? 'bg-primario text-white' : 'bg-hover-fila text-texto-secundario'}`}
              >
                {o.contador}
              </span>
            ) : null}
          </button>
        );
      })}
    </div>
  );
}

// Estado vacío. Capa: shared/ui.
/** Mensaje cuando no hay datos. */
export function EstadoVacio({ titulo, descripcion }: { titulo: string; descripcion?: string }) {
  return (
    <div className="rounded-tarjeta border border-dashed border-borde px-6 py-10 text-center">
      <div className="text-[14px] font-medium text-texto">{titulo}</div>
      {descripcion ? (
        <div className="mt-1 text-[14px] text-texto-secundario">{descripcion}</div>
      ) : null}
    </div>
  );
}

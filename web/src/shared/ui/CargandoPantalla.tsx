// Estado de carga global, liviano (solo CSS). Capa: UI compartida.
export function CargandoPantalla({
  texto = 'Cargando...',
  pantallaCompleta = true,
}: {
  texto?: string;
  pantallaCompleta?: boolean;
}) {
  return (
    <div
      className={
        pantallaCompleta
          ? 'flex min-h-[100dvh] items-center justify-center bg-fondo-pagina px-6'
          : 'flex items-center justify-center px-6 py-16'
      }
      role="status"
      aria-live="polite"
      aria-busy="true"
    >
      <div className="flex flex-col items-center gap-4 text-center">
        <span className="cargando-marca" aria-hidden="true" />
        <p className="text-[14px] font-medium text-texto-secundario">{texto}</p>
      </div>
    </div>
  );
}

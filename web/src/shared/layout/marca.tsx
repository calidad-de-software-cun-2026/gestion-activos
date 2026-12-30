// Logo y nombre de la app, y avatar con iniciales. Capa: shared/layout.
import { iniciales } from './iniciales';

/** Logo y nombre. Usado por el layout y el login. */
export function Marca({ subtitulo = 'Help desk' }: { subtitulo?: string }) {
  return (
    <div className="flex items-center gap-3">
      <img
        src="/cundesk.jpg"
        alt="CunDesk"
        className="h-9 w-9 shrink-0 rounded-[10px] object-cover object-top shadow-[0_4px_12px_rgba(17,24,39,0.12)]"
      />
      <div className="leading-tight">
        <div className="text-[14px] font-semibold tracking-[-0.01em] text-texto">CunDesk</div>
        <div className="text-[12px] text-texto-secundario">{subtitulo}</div>
      </div>
    </div>
  );
}

/** Círculo con las iniciales del usuario. */
export function Avatar({ nombre }: { nombre: string }) {
  return (
    <div
      aria-hidden
      className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-primario-suave text-[12px] font-semibold text-primario"
    >
      {iniciales(nombre)}
    </div>
  );
}

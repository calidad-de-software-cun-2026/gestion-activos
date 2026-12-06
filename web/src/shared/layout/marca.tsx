// Logo y nombre de la app, y avatar con iniciales. Capa: shared/layout.
import { Boxes } from 'lucide-react';
import { iniciales } from './iniciales';

/** Logo con degradado y nombre. Usado por el layout y el login. */
export function Marca({ subtitulo = 'Help desk' }: { subtitulo?: string }) {
  return (
    <div className="flex items-center gap-3">
      <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-[10px] bg-gradient-to-br from-primario to-primario-hover text-white shadow-[0_4px_12px_rgba(37,99,235,0.25)]">
        <Boxes size={20} aria-hidden />
      </div>
      <div className="leading-tight">
        <div className="text-[14px] font-semibold tracking-[-0.01em] text-texto">
          Gestión de Activos
        </div>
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

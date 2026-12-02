// Página de inicio del panel admin.
// Capa: módulo inicio/presentación; usada como marcador de Fase 4.

import type { Perfil } from '../auth/auth.api';

/** Muestra saludo inicial al administrador. Usada en ruta / (RF-01). */
export function InicioPagina({ perfil }: { perfil: Perfil }) {
  return (
    <section>
      <h1 className="text-[length:var(--tamano-24)] font-[var(--peso-semibold)] text-[var(--texto)]">
        Hola, {perfil.nombre}
      </h1>
      <p className="mt-2 text-[length:var(--tamano-14)] text-[var(--texto-secundario)]">
        Este es el panel de administración. Los módulos operativos se habilitarán en fases
        siguientes.
      </p>
    </section>
  );
}

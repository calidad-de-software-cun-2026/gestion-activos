// Indicador visual de fortaleza y requisitos de contraseña.
// Capa: shared/ui; usado por CambiarContrasenaPagina y cualquier formulario de contraseña.

import { Check, X } from 'lucide-react';

/** Requisito individual que debe cumplir la contraseña. */
interface Requisito {
  /** Identificador único del requisito. */
  clave: string;
  /** Texto que se muestra al usuario. */
  etiqueta: string;
  /** Función que comprueba si la contraseña cumple el requisito. */
  cumplido: (contrasena: string) => boolean;
}

const REQUISITOS: Requisito[] = [
  {
    clave: 'longitud',
    etiqueta: 'Mínimo 12 caracteres',
    cumplido: (c) => c.length >= 12,
  },
  {
    clave: 'mayuscula',
    etiqueta: 'Al menos una mayúscula (A-Z)',
    cumplido: (c) => /[A-Z]/.test(c),
  },
  {
    clave: 'minuscula',
    etiqueta: 'Al menos una minúscula (a-z)',
    cumplido: (c) => /[a-z]/.test(c),
  },
  {
    clave: 'numero',
    etiqueta: 'Al menos un número (0-9)',
    cumplido: (c) => /[0-9]/.test(c),
  },
  {
    clave: 'especial',
    etiqueta: 'Al menos un carácter especial (!@#$%…)',
    cumplido: (c) => /[^A-Za-z0-9]/.test(c),
  },
];

/** Calcula cuántos requisitos cumple la contraseña (0–5). */
export function calcularFuerza(contrasena: string): number {
  return REQUISITOS.filter((r) => r.cumplido(contrasena)).length;
}

/** Devuelve true si todos los requisitos se cumplen. Usada por validación del formulario. */
export function contrasenaEsValida(contrasena: string): boolean {
  return calcularFuerza(contrasena) === REQUISITOS.length;
}

/** Devuelve true si la contraseña cumple solo el requisito mínimo de longitud para el backend. */
export function longitudMinimaCumplida(contrasena: string): boolean {
  return contrasena.length >= 12;
}

// Colores del indicador de barra según nivel de fuerza (0–5).
const COLOR_BARRA: Record<number, string> = {
  0: 'bg-borde',
  1: 'bg-error',
  2: 'bg-orange-400',
  3: 'bg-yellow-400',
  4: 'bg-blue-400',
  5: 'bg-green-500',
};

const ETIQUETA_FUERZA: Record<number, string> = {
  0: '',
  1: 'Muy débil',
  2: 'Débil',
  3: 'Regular',
  4: 'Buena',
  5: 'Fuerte',
};

const COLOR_ETIQUETA: Record<number, string> = {
  0: 'text-texto-secundario',
  1: 'text-error',
  2: 'text-orange-500',
  3: 'text-yellow-600',
  4: 'text-blue-600',
  5: 'text-green-600',
};

interface IndicadorContrasenaProps {
  /** Contraseña que se evalúa en tiempo real. */
  contrasena: string;
  /** Si es false, el componente no se renderiza (ej. cuando el campo está vacío). */
  visible?: boolean;
}

/**
 * Muestra una barra de fuerza y la lista de requisitos con check verde / X roja.
 * Se muestra en cuanto el usuario empieza a escribir y desaparece si borra todo.
 */
export function IndicadorContrasena({ contrasena, visible = true }: IndicadorContrasenaProps) {
  if (!visible || contrasena.length === 0) return null;

  const fuerza = calcularFuerza(contrasena);
  const colorBarra = COLOR_BARRA[fuerza] ?? COLOR_BARRA[0];
  const etiqueta = ETIQUETA_FUERZA[fuerza] ?? '';
  const colorEtiqueta = COLOR_ETIQUETA[fuerza] ?? COLOR_ETIQUETA[0];

  return (
    <div
      className="mt-2 space-y-2"
      role="status"
      aria-label="Indicador de fortaleza de contraseña"
      aria-live="polite"
    >
      {/* Barra de fuerza */}
      <div className="flex items-center gap-2">
        <div
          className="relative h-1.5 flex-1 overflow-hidden rounded-full bg-borde"
          aria-hidden="true"
        >
          <div
            className={`absolute inset-y-0 left-0 rounded-full transition-all duration-300 ease-out ${colorBarra}`}
            style={{ width: `${(fuerza / REQUISITOS.length) * 100}%` }}
          />
        </div>
        {etiqueta && (
          <span className={`text-[11px] font-medium ${colorEtiqueta}`}>{etiqueta}</span>
        )}
      </div>

      {/* Lista de requisitos */}
      <ul className="space-y-1" aria-label="Requisitos de contraseña">
        {REQUISITOS.map((req) => {
          const cumple = req.cumplido(contrasena);
          return (
            <li
              key={req.clave}
              className={`flex items-center gap-1.5 text-[12px] transition-colors duration-150 ${
                cumple ? 'text-green-600' : 'text-texto-secundario'
              }`}
            >
              {cumple ? (
                <Check
                  size={12}
                  className="shrink-0 text-green-500"
                  aria-label="Cumplido"
                  aria-hidden="true"
                />
              ) : (
                <X
                  size={12}
                  className="shrink-0 text-texto-secundario"
                  aria-label="Pendiente"
                  aria-hidden="true"
                />
              )}
              <span>{req.etiqueta}</span>
              <span className="sr-only">{cumple ? '(cumplido)' : '(pendiente)'}</span>
            </li>
          );
        })}
      </ul>
    </div>
  );
}

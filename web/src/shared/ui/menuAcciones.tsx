// Menú de acciones por fila o tarjeta (botón de tres puntos). Capa: shared/ui.
// Usa la API popover: el menú se pinta en la capa superior y la tabla no lo recorta.
import { useId, useRef, type KeyboardEvent, type ToggleEvent } from 'react';
import { Link } from 'react-router-dom';
import { EllipsisVertical, type LucideIcon } from 'lucide-react';

interface AccionBase {
  etiqueta: string;
  icono: LucideIcon;
  /** Acción destructiva: va en rojo y separada de las anteriores. */
  peligro?: boolean;
}

/** Una acción ejecuta algo (`onElegir`) o lleva a otra página (`to`). */
export type AccionMenu = AccionBase &
  ({ onElegir: () => void; to?: undefined } | { to: string; onElegir?: undefined });

/** Botón ⋮ con las acciones de un registro. Usado por tablas y tarjetas de los tres roles. */
export function MenuAcciones({ nombre, acciones }: { nombre: string; acciones: AccionMenu[] }) {
  const id = useId();
  const boton = useRef<HTMLButtonElement>(null);
  const menu = useRef<HTMLDivElement>(null);
  const abiertoConTeclado = useRef(false);

  if (acciones.length === 0) return null;

  const opciones = () => [
    ...(menu.current?.querySelectorAll<HTMLElement>('[role="menuitem"]') ?? []),
  ];

  const cerrar = () => {
    boton.current?.focus();
    menu.current?.hidePopover?.();
  };

  const alCambiar = (e: ToggleEvent<HTMLDivElement>) => {
    const abierto = e.newState === 'open';
    boton.current?.setAttribute('aria-expanded', String(abierto));
    if (!abierto || !boton.current || !menu.current) return;
    // Navegadores sin posicionamiento por ancla: se ubica a mano junto al botón.
    if (!CSS.supports('position-area', 'block-end')) {
      const b = boton.current.getBoundingClientRect();
      const { offsetHeight: alto, offsetWidth: ancho } = menu.current;
      const cabeAbajo = b.bottom + 4 + alto <= window.innerHeight;
      menu.current.style.left = `${Math.max(8, b.right - ancho)}px`;
      menu.current.style.top = `${cabeAbajo ? b.bottom + 4 : Math.max(8, b.top - alto - 4)}px`;
    }
    if (abiertoConTeclado.current) opciones()[0]?.focus();
  };

  const teclaEnBoton = (e: KeyboardEvent) => {
    if (e.key !== 'ArrowDown') return;
    e.preventDefault();
    if (menu.current?.matches(':popover-open')) opciones()[0]?.focus();
    else boton.current?.click();
  };

  const teclaEnMenu = (e: KeyboardEvent) => {
    if (e.key === 'Tab') {
      cerrar();
      return;
    }
    const lista = opciones();
    const actual = lista.indexOf(document.activeElement as HTMLElement);
    const destinos: Record<string, number> = {
      ArrowDown: (actual + 1) % lista.length,
      ArrowUp: (actual - 1 + lista.length) % lista.length,
      Home: 0,
      End: lista.length - 1,
    };
    const destino = destinos[e.key];
    if (destino === undefined) return;
    e.preventDefault();
    lista[destino]?.focus();
  };

  return (
    <>
      <button
        ref={boton}
        id={`${id}-boton`}
        type="button"
        aria-label={`Acciones de ${nombre}`}
        aria-haspopup="menu"
        aria-expanded="false"
        popoverTarget={`${id}-menu`}
        onClick={(e) => {
          // Un clic sin puntero (Enter, Espacio, flecha) lleva el foco a la primera opción.
          abiertoConTeclado.current = e.detail === 0;
        }}
        onKeyDown={teclaEnBoton}
        className="no-imprimir inline-grid h-10 w-10 shrink-0 place-items-center rounded-control border border-transparent text-texto-secundario transition-colors hover:border-borde hover:bg-superficie hover:text-texto aria-expanded:border-borde aria-expanded:bg-superficie aria-expanded:text-texto"
      >
        <EllipsisVertical size={20} aria-hidden />
      </button>
      <div
        ref={menu}
        id={`${id}-menu`}
        popover="auto"
        role="menu"
        aria-labelledby={`${id}-boton`}
        onToggle={alCambiar}
        onKeyDown={teclaEnMenu}
        className="menu-acciones"
      >
        {acciones.map(({ etiqueta, icono: Icono, peligro, to, onElegir }, i) => {
          const comun = {
            role: 'menuitem',
            tabIndex: -1,
            className: `menu-accion ${peligro ? 'menu-accion-peligro' : ''} ${peligro && i > 0 ? 'menu-accion-separada' : ''}`,
          };
          const contenido = (
            <>
              <Icono size={18} aria-hidden /> {etiqueta}
            </>
          );
          return to !== undefined ? (
            <Link key={etiqueta} to={to} {...comun} onClick={cerrar}>
              {contenido}
            </Link>
          ) : (
            <button
              key={etiqueta}
              type="button"
              {...comun}
              onClick={() => {
                cerrar();
                onElegir();
              }}
            >
              {contenido}
            </button>
          );
        })}
      </div>
    </>
  );
}

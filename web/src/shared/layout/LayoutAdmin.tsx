// Layout principal del panel admin. Capa: shared/layout (RF-01).
// Pantalla grande: menú lateral fijo. Pantalla pequeña: barra arriba con un menú que se
// desliza de lado; la opción activa se centra sola con una animación suave.
import { useEffect, useRef } from 'react';
import { NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom';
import { LayoutDashboard, Laptop, Users, Ticket, LogOut } from 'lucide-react';
import { cerrarSesion } from '../../modules/auth/auth.api';
import type { Perfil } from '../../modules/auth/auth.api';
import { Button } from '../ui/button';
import { useTickets } from '../../modules/tickets/useTickets';
import { Avatar, Marca } from './marca';

const NOMBRE_ROL = { admin: 'Administrador', tecnico: 'Técnico', empleado: 'Empleado' } as const;
const enlaces = [
  { to: '/', etiqueta: 'Inicio', icono: LayoutDashboard },
  { to: '/equipos', etiqueta: 'Equipos', icono: Laptop },
  { to: '/usuarios', etiqueta: 'Usuarios', icono: Users },
  { to: '/tickets', etiqueta: 'Tickets', icono: Ticket },
];

function Contador({ valor }: { valor: number }) {
  if (valor <= 0) return null;
  return (
    <span
      className="ml-auto rounded-full bg-primario px-2 text-[12px] font-semibold text-white"
      aria-label={`${valor} tickets sin asignar`}
    >
      {valor}
    </span>
  );
}

/** Estructura visual del panel admin. Usada por rutas protegidas. */
export function LayoutAdmin({ perfil }: { perfil: Perfil }) {
  const navigate = useNavigate();
  const { pathname } = useLocation();
  const menuMovil = useRef<HTMLElement>(null);
  // Tickets abiertos sin técnico: lo primero que el admin debe atender (se actualiza por Realtime).
  const { data: tickets = [] } = useTickets();
  const sinAsignar = tickets.filter((t) => t.estado === 'abierto' && !t.tecnico_id).length;

  // En el menú deslizable, trae a la vista la opción activa.
  useEffect(() => {
    const activo = menuMovil.current?.querySelector<HTMLElement>('[aria-current="page"]');
    activo?.scrollIntoView?.({ behavior: 'smooth', inline: 'center', block: 'nearest' });
  }, [pathname]);

  const salir = async () => {
    await cerrarSesion();
    navigate('/login', { replace: true });
  };

  return (
    <div className="min-h-screen bg-fondo-pagina text-texto">
      <aside className="no-imprimir fixed inset-y-0 left-0 hidden w-[256px] flex-col border-r border-borde bg-superficie lg:flex">
        <div className="px-5 pb-6 pt-6">
          <Marca />
        </div>
        <div className="px-6 pb-2 text-[11px] font-semibold uppercase tracking-[0.08em] text-texto-secundario">
          Menú
        </div>
        <nav aria-label="Menú principal" className="space-y-1 px-3">
          {enlaces.map(({ to, etiqueta, icono: Icono }) => (
            <NavLink
              key={to}
              to={to}
              end={to === '/'}
              className={({ isActive }) =>
                `group relative flex items-center gap-3 rounded-control px-3 py-2.5 text-[14px] transition-colors duration-200 ease-out ${isActive ? 'bg-primario-suave font-semibold text-primario' : 'font-medium text-texto hover:bg-hover-fila'}`
              }
            >
              {({ isActive }) => (
                <>
                  <span
                    aria-hidden
                    className={`absolute left-0 top-1/2 h-5 w-[3px] -translate-y-1/2 rounded-r-full bg-primario transition-all duration-300 ease-out ${isActive ? 'scale-y-100 opacity-100' : 'scale-y-0 opacity-0'}`}
                  />
                  <Icono
                    size={18}
                    className={
                      isActive ? 'text-primario' : 'text-texto-secundario group-hover:text-texto'
                    }
                  />
                  <span>{etiqueta}</span>
                  {to === '/tickets' ? <Contador valor={sinAsignar} /> : null}
                </>
              )}
            </NavLink>
          ))}
        </nav>
        <div className="mt-auto border-t border-borde p-4">
          <div className="flex items-center gap-3 px-1">
            <Avatar nombre={perfil.nombre} />
            <div className="min-w-0">
              <div className="truncate text-[14px] font-semibold">{perfil.nombre}</div>
              <div className="text-[12px] text-texto-secundario">{NOMBRE_ROL[perfil.rol]}</div>
            </div>
          </div>
          <Button variante="secundario" className="mt-3 w-full" onClick={salir}>
            <LogOut size={16} /> Cerrar sesión
          </Button>
        </div>
      </aside>

      <header className="no-imprimir sticky top-0 z-30 border-b border-borde bg-superficie/90 backdrop-blur-md lg:hidden">
        <div className="flex items-center justify-between gap-3 px-4 py-3">
          <Marca />
          <div className="flex items-center gap-1">
            <Avatar nombre={perfil.nombre} />
            <button
              type="button"
              aria-label="Cerrar sesión"
              onClick={salir}
              className="rounded-control p-2 text-texto-secundario transition-colors hover:bg-hover-fila hover:text-texto"
            >
              <LogOut size={18} />
            </button>
          </div>
        </div>
        <nav
          ref={menuMovil}
          aria-label="Menú principal"
          className="menu-deslizable flex snap-x gap-2 overflow-x-auto scroll-smooth px-4 pb-3"
        >
          {enlaces.map(({ to, etiqueta, icono: Icono }) => (
            <NavLink
              key={to}
              to={to}
              end={to === '/'}
              className={({ isActive }) =>
                `flex shrink-0 snap-start items-center gap-2 whitespace-nowrap rounded-full border px-4 py-2 text-[14px] transition-all duration-300 ease-out ${isActive ? 'border-primario/20 bg-primario-suave font-semibold text-primario' : 'border-borde bg-superficie font-medium text-texto-secundario hover:text-texto'}`
              }
            >
              <Icono size={16} />
              <span>{etiqueta}</span>
              {to === '/tickets' ? <Contador valor={sinAsignar} /> : null}
            </NavLink>
          ))}
        </nav>
      </header>

      <main className="px-4 py-6 sm:px-6 lg:ml-[256px] lg:px-10 lg:py-8">
        <div key={pathname} className="entrar mx-auto max-w-[1280px]">
          <Outlet />
        </div>
      </main>
    </div>
  );
}

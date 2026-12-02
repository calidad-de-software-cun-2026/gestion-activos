// Layout principal del panel admin.
// Capa: shared/layout; usado por rutas protegidas de administrador (RF-01).

import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import { LayoutDashboard, Laptop, Users, Ticket, Wrench, LogOut } from 'lucide-react';
import { cerrarSesion } from '../../modules/auth/auth.api';
import type { Perfil } from '../../modules/auth/auth.api';
import { Button } from '../ui/button';

const NOMBRE_ROL = { admin: 'Administrador', tecnico: 'Técnico', empleado: 'Empleado' } as const;

const enlaces = [
  { to: '/', etiqueta: 'Inicio', icono: LayoutDashboard, deshabilitado: false },
  { to: '/equipos', etiqueta: 'Equipos', icono: Laptop, deshabilitado: true },
  { to: '/usuarios', etiqueta: 'Usuarios', icono: Users, deshabilitado: true },
  { to: '/tickets', etiqueta: 'Tickets', icono: Ticket, deshabilitado: true },
  { to: '/mantenimientos', etiqueta: 'Mantenimientos', icono: Wrench, deshabilitado: true },
];

/** Estructura visual del panel admin. Usada por rutas / protegidas (RF-01). */
export function LayoutAdmin({ perfil }: { perfil: Perfil }) {
  const navigate = useNavigate();

  const salir = async () => {
    await cerrarSesion();
    navigate('/login', { replace: true });
  };

  return (
    <div className="min-h-screen bg-[var(--fondo-pagina)] text-[var(--texto)]">
      <aside className="fixed inset-y-0 left-0 w-[240px] border-r border-[var(--borde)] bg-[var(--superficie)] px-4 py-6">
        <div className="px-2 text-[length:var(--tamano-16)] font-[var(--peso-semibold)]">
          Gestión de Activos
        </div>
        <nav className="mt-8 space-y-1">
          {enlaces.map(({ to, etiqueta, icono: Icono, deshabilitado }) => {
            if (deshabilitado) {
              return (
                <div
                  key={etiqueta}
                  className="flex items-center gap-3 rounded-[var(--radio-control)] px-2 py-2 text-[var(--texto-secundario)] opacity-60"
                >
                  <Icono size={18} />
                  <span className="text-[length:var(--tamano-14)]">{etiqueta}</span>
                  <span className="ml-auto text-[length:var(--tamano-12)]">Próximamente</span>
                </div>
              );
            }
            return (
              <NavLink
                key={etiqueta}
                to={to}
                end
                className={({ isActive }) =>
                  `flex items-center gap-3 rounded-[var(--radio-control)] px-2 py-2 text-[length:var(--tamano-14)] transition-[background-color,color] duration-[var(--transicion-duracion)] ease-out ${
                    isActive
                      ? 'bg-[var(--hover-fila)] text-[var(--texto)] font-[var(--peso-medio)]'
                      : 'text-[var(--texto-secundario)] hover:bg-[var(--hover-fila)]'
                  }`
                }
              >
                <Icono size={18} />
                <span>{etiqueta}</span>
              </NavLink>
            );
          })}
        </nav>

        <div className="absolute inset-x-4 bottom-6 border-t border-[var(--borde)] pt-4">
          <div className="px-2 text-[length:var(--tamano-14)] font-[var(--peso-medio)]">
            {perfil.nombre}
          </div>
          <div className="px-2 text-[length:var(--tamano-12)] text-[var(--texto-secundario)]">
            {NOMBRE_ROL[perfil.rol]}
          </div>
          <Button variante="secundario" className="mt-3 w-full justify-start gap-2" onClick={salir}>
            <LogOut size={16} /> Cerrar sesión
          </Button>
        </div>
      </aside>

      <main className="ml-[240px] p-8">
        <Outlet />
      </main>
    </div>
  );
}

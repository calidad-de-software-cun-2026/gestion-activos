// Layout principal del panel admin. Capa: shared/layout (RF-01).
import { NavLink, Outlet, useNavigate } from 'react-router-dom';
import { LayoutDashboard, Laptop, Users, Ticket, Wrench, LogOut } from 'lucide-react';
import { cerrarSesion } from '../../modules/auth/auth.api';
import type { Perfil } from '../../modules/auth/auth.api';
import { Button } from '../ui/button';
import { useTickets } from '../../modules/tickets/useTickets';

const NOMBRE_ROL = { admin: 'Administrador', tecnico: 'Técnico', empleado: 'Empleado' } as const;
const enlaces = [
  { to: '/', etiqueta: 'Inicio', icono: LayoutDashboard, activo: true },
  { to: '/equipos', etiqueta: 'Equipos', icono: Laptop, activo: true },
  { to: '/usuarios', etiqueta: 'Usuarios', icono: Users, activo: true },
  { to: '/tickets', etiqueta: 'Tickets', icono: Ticket, activo: true },
  { to: '/mantenimientos', etiqueta: 'Mantenimientos', icono: Wrench, activo: false },
];

/** Estructura visual del panel admin. Usada por rutas protegidas. */
export function LayoutAdmin({ perfil }: { perfil: Perfil }) {
  const navigate = useNavigate();
  // Tickets abiertos sin técnico: lo primero que el admin debe atender (se actualiza por Realtime).
  const { data: tickets = [] } = useTickets();
  const sinAsignar = tickets.filter((t) => t.estado === 'abierto' && !t.tecnico_id).length;
  const salir = async () => {
    await cerrarSesion();
    navigate('/login', { replace: true });
  };

  return (
    <div className="min-h-screen bg-fondo-pagina text-texto">
      <aside className="no-imprimir fixed inset-y-0 left-0 w-[240px] border-r border-borde bg-superficie px-4 py-6">
        <div className="px-2 text-[16px] font-semibold">Gestión de Activos</div>
        <nav className="mt-8 space-y-1">
          {enlaces.map(({ to, etiqueta, icono: Icono, activo }) =>
            activo ? (
              <NavLink
                key={etiqueta}
                to={to}
                end={to === '/'}
                className={({ isActive }) =>
                  `flex items-center gap-3 rounded-control px-2 py-2 text-[14px] transition-[background-color,color] duration-[180ms] ease-out ${isActive ? 'bg-hover-fila text-texto font-medium' : 'text-texto-secundario hover:bg-hover-fila'}`
                }
              >
                <Icono size={18} />
                <span>{etiqueta}</span>
                {to === '/tickets' && sinAsignar > 0 ? (
                  <span
                    className="ml-auto rounded-full bg-primario px-2 text-[12px] font-medium text-white"
                    aria-label={`${sinAsignar} tickets sin asignar`}
                  >
                    {sinAsignar}
                  </span>
                ) : null}
              </NavLink>
            ) : (
              <div
                key={etiqueta}
                className="flex items-center gap-3 rounded-control px-2 py-2 text-texto-secundario opacity-60"
              >
                <Icono size={18} />
                <span className="text-[14px]">{etiqueta}</span>
                <span className="ml-auto text-[12px]">Próximamente</span>
              </div>
            ),
          )}
        </nav>
        <div className="absolute inset-x-4 bottom-6 border-t border-borde pt-4">
          <div className="px-2 text-[14px] font-medium">{perfil.nombre}</div>
          <div className="px-2 text-[12px] text-texto-secundario">{NOMBRE_ROL[perfil.rol]}</div>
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

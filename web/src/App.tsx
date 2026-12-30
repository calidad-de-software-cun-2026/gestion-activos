// Composición principal de rutas web. Capa: app/routing (RF-01).
// Cada rol tiene su parte: admin en "/", técnico en "/tecnico" y empleado en "/empleado".
import { lazy, Suspense } from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { RutaProtegida } from './core/RutaProtegida';
import { ProveedorToast } from './shared/ui/toast';
import { CargandoPantalla } from './shared/ui/CargandoPantalla';
import { useSesion } from './modules/auth/useSesion';
import { LayoutPrincipal } from './shared/layout/LayoutPrincipal';

const LoginPagina = lazy(() =>
  import('./modules/auth/LoginPagina').then((m) => ({ default: m.LoginPagina })),
);
const SinAccesoPagina = lazy(() =>
  import('./modules/auth/SinAccesoPagina').then((m) => ({ default: m.SinAccesoPagina })),
);
const CambiarContrasenaPagina = lazy(() =>
  import('./modules/auth/CambiarContrasenaPagina').then((m) => ({
    default: m.CambiarContrasenaPagina,
  })),
);
const InicioPagina = lazy(() =>
  import('./modules/inicio/InicioPagina').then((m) => ({ default: m.InicioPagina })),
);
const UsuariosPagina = lazy(() =>
  import('./modules/usuarios/UsuariosPagina').then((m) => ({ default: m.UsuariosPagina })),
);
const TicketsPagina = lazy(() =>
  import('./modules/tickets/TicketsPagina').then((m) => ({ default: m.TicketsPagina })),
);
const TicketDetallePagina = lazy(() =>
  import('./modules/tickets/TicketDetallePagina').then((m) => ({ default: m.TicketDetallePagina })),
);
const EquiposPagina = lazy(() =>
  import('./modules/equipos/EquiposPagina').then((m) => ({ default: m.EquiposPagina })),
);
const EquipoDetallePagina = lazy(() =>
  import('./modules/equipos/EquipoDetallePagina').then((m) => ({ default: m.EquipoDetallePagina })),
);

const perezoso = <T extends Record<string, React.ComponentType<never>>>(
  cargar: () => Promise<T>,
  nombre: keyof T,
) => lazy(() => cargar().then((m) => ({ default: m[nombre] as React.ComponentType })));

const TecnicoTicketsPagina = perezoso(
  () => import('./modules/tecnico/TecnicoTicketsPagina'),
  'TecnicoTicketsPagina',
);
const TecnicoTicketPagina = perezoso(
  () => import('./modules/tecnico/TecnicoTicketPagina'),
  'TecnicoTicketPagina',
);
const TecnicoMantenimientosPagina = perezoso(
  () => import('./modules/tecnico/TecnicoMantenimientosPagina'),
  'TecnicoMantenimientosPagina',
);
const RegistrarMantenimientoPagina = perezoso(
  () => import('./modules/tecnico/RegistrarMantenimientoPagina'),
  'RegistrarMantenimientoPagina',
);
const EmpleadoEquiposPagina = perezoso(
  () => import('./modules/empleado/EmpleadoEquiposPagina'),
  'EmpleadoEquiposPagina',
);
const EmpleadoTicketsPagina = perezoso(
  () => import('./modules/empleado/EmpleadoTicketsPagina'),
  'EmpleadoTicketsPagina',
);
const EmpleadoTicketPagina = perezoso(
  () => import('./modules/empleado/EmpleadoTicketPagina'),
  'EmpleadoTicketPagina',
);
const ReportarFallaPagina = perezoso(
  () => import('./modules/empleado/ReportarFallaPagina'),
  'ReportarFallaPagina',
);
const HistorialEquipoPagina = lazy(() =>
  import('./modules/mantenimientos/HistorialEquipoPagina').then((m) => ({
    default: m.HistorialEquipoPagina,
  })),
);

function Cargando() {
  return <CargandoPantalla />;
}

/** Define el árbol de rutas de la aplicación web. Usada por main.tsx. */
export default function App() {
  const estado = useSesion();
  const layout = estado.perfil ? <LayoutPrincipal perfil={estado.perfil} /> : <div />;
  return (
    <ProveedorToast>
      <BrowserRouter>
        <Suspense fallback={<Cargando />}>
          <Routes>
            <Route path="/login" element={<LoginPagina estado={estado} />} />
            <Route path="/sin-acceso" element={<SinAccesoPagina estado={estado} />} />
            <Route element={<RutaProtegida estado={estado} />}>
              <Route
                path="/cambiar-contrasena"
                element={<CambiarContrasenaPagina estado={estado} />}
              />
            </Route>
            <Route element={<RutaProtegida estado={estado} rolesPermitidos={['admin']} />}>
              <Route element={layout}>
                <Route
                  path="/"
                  element={estado.perfil ? <InicioPagina perfil={estado.perfil} /> : <div />}
                />
                <Route path="/usuarios" element={<UsuariosPagina />} />
                <Route path="/equipos" element={<EquiposPagina />} />
                <Route path="/tickets" element={<TicketsPagina />} />
                <Route path="/tickets/:id" element={<TicketDetallePagina />} />
                <Route path="/equipos/:id" element={<EquipoDetallePagina />} />
              </Route>
            </Route>
            <Route element={<RutaProtegida estado={estado} rolesPermitidos={['tecnico']} />}>
              <Route path="/tecnico" element={layout}>
                <Route index element={<Navigate to="tickets" replace />} />
                <Route path="tickets" element={<TecnicoTicketsPagina />} />
                <Route path="tickets/:id" element={<TecnicoTicketPagina />} />
                <Route path="mantenimientos" element={<TecnicoMantenimientosPagina />} />
                <Route path="mantenimientos/nuevo" element={<RegistrarMantenimientoPagina />} />
                <Route
                  path="equipos/:id/historial"
                  element={
                    <HistorialEquipoPagina
                      volver={{ to: '/tecnico/tickets', etiqueta: 'Mis tickets' }}
                      rutaTicket={null}
                    />
                  }
                />
              </Route>
            </Route>
            <Route element={<RutaProtegida estado={estado} rolesPermitidos={['empleado']} />}>
              <Route path="/empleado" element={layout}>
                <Route index element={<Navigate to="equipos" replace />} />
                <Route path="equipos" element={<EmpleadoEquiposPagina />} />
                <Route path="tickets" element={<EmpleadoTicketsPagina />} />
                <Route path="tickets/:id" element={<EmpleadoTicketPagina />} />
                <Route path="reportar" element={<ReportarFallaPagina />} />
                <Route
                  path="equipos/:id/historial"
                  element={
                    <HistorialEquipoPagina
                      volver={{ to: '/empleado/equipos', etiqueta: 'Mis equipos' }}
                      rutaTicket={(id) => `/empleado/tickets/${id}`}
                    />
                  }
                />
              </Route>
            </Route>
            <Route path="*" element={<Navigate to="/" replace />} />
          </Routes>
        </Suspense>
      </BrowserRouter>
    </ProveedorToast>
  );
}

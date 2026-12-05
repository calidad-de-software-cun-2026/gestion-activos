// Composición principal de rutas web. Capa: app/routing (RF-01/RF-02/RF-03).
import { lazy, Suspense } from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { RutaProtegida } from './core/RutaProtegida';
import { ProveedorToast } from './shared/ui/toast';
import { useSesion } from './modules/auth/useSesion';
import { LayoutAdmin } from './shared/layout/LayoutAdmin';

const LoginPagina = lazy(() =>
  import('./modules/auth/LoginPagina').then((m) => ({ default: m.LoginPagina })),
);
const SinAccesoPagina = lazy(() =>
  import('./modules/auth/SinAccesoPagina').then((m) => ({ default: m.SinAccesoPagina })),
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

function Cargando() {
  return <div className="p-8 text-[14px] text-texto-secundario">Cargando...</div>;
}

/** Define el árbol de rutas de la aplicación web. Usada por main.tsx. */
export default function App() {
  const estado = useSesion();
  return (
    <ProveedorToast>
      <BrowserRouter>
        <Suspense fallback={<Cargando />}>
          <Routes>
            <Route path="/login" element={<LoginPagina estado={estado} />} />
            <Route path="/sin-acceso" element={<SinAccesoPagina estado={estado} />} />
            <Route element={<RutaProtegida estado={estado} rolesPermitidos={['admin']} />}>
              <Route element={estado.perfil ? <LayoutAdmin perfil={estado.perfil} /> : <div />}>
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
            <Route path="*" element={<Navigate to="/" replace />} />
          </Routes>
        </Suspense>
      </BrowserRouter>
    </ProveedorToast>
  );
}

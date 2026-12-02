// Composición principal de rutas web.
// Capa: app/routing; conecta sesión, guardas y páginas (RF-01).

import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { RutaProtegida } from './core/RutaProtegida';
import { LoginPagina } from './modules/auth/LoginPagina';
import { SinAccesoPagina } from './modules/auth/SinAccesoPagina';
import { useSesion } from './modules/auth/useSesion';
import { InicioPagina } from './modules/inicio/InicioPagina';
import { LayoutAdmin } from './shared/layout/LayoutAdmin';

/** Define el árbol de rutas de la aplicación web. Usada por main.tsx. */
export default function App() {
  const estado = useSesion();

  return (
    <BrowserRouter>
      <Routes>
        <Route path="/login" element={<LoginPagina estado={estado} />} />
        <Route path="/sin-acceso" element={<SinAccesoPagina estado={estado} />} />

        <Route element={<RutaProtegida estado={estado} rolesPermitidos={['admin']} />}>
          <Route element={estado.perfil ? <LayoutAdmin perfil={estado.perfil} /> : <div />}>
            <Route
              path="/"
              element={estado.perfil ? <InicioPagina perfil={estado.perfil} /> : <div />}
            />
          </Route>
        </Route>

        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    </BrowserRouter>
  );
}

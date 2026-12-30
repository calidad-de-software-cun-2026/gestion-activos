// Pruebas de guarda de rutas web.
// Capa: tests; valida comportamiento de RutaProtegida (RF-01).

import { MemoryRouter, Route, Routes } from 'react-router-dom';
import { render, screen } from '@testing-library/react';
import { RutaProtegida } from '../core/RutaProtegida';
import type { EstadoSesion } from '../modules/auth/useSesion';

function renderConEstado(estado: EstadoSesion) {
  return render(
    <MemoryRouter initialEntries={['/privada']}>
      <Routes>
        <Route path="/login" element={<div>LOGIN</div>} />
        <Route path="/sin-acceso" element={<div>SIN_ACCESO</div>} />
        <Route path="/tecnico/tickets" element={<div>INICIO_TECNICO</div>} />
        <Route path="/cambiar-contrasena" element={<div>CAMBIO_CONTRASENA</div>} />
        <Route element={<RutaProtegida estado={estado} rolesPermitidos={['admin']} />}>
          <Route path="/privada" element={<div>PRIVADA</div>} />
        </Route>
      </Routes>
    </MemoryRouter>,
  );
}

const base: EstadoSesion = { sesion: null, perfil: null, cargando: false, error: null };

test('RF-01: muestra cargando', () => {
  renderConEstado({ ...base, cargando: true });
  expect(screen.getByText('Cargando...')).toBeInTheDocument();
});

test('RF-01: sin sesión redirige a login', () => {
  renderConEstado(base);
  expect(screen.getByText('LOGIN')).toBeInTheDocument();
});

test('RF-01: perfil vacío redirige a login', () => {
  renderConEstado({
    ...base,
    sesion: { user: { id: 'u1' } } as EstadoSesion['sesion'],
    perfil: null,
    error: 'desactivada',
  });
  expect(screen.getByText('LOGIN')).toBeInTheDocument();
});

test('RF-01: un técnico en una ruta del admin va a su propio inicio', () => {
  renderConEstado({
    ...base,
    sesion: { user: { id: 'u1' } } as EstadoSesion['sesion'],
    perfil: { id: 'u1', nombre: 'T', rol: 'tecnico', activo: true },
  });
  expect(screen.getByText('INICIO_TECNICO')).toBeInTheDocument();
});

test('RF-01: usuario nuevo sin cambiar contraseña va a la pantalla de cambio', () => {
  renderConEstado({
    ...base,
    sesion: { user: { id: 'u1' } } as EstadoSesion['sesion'],
    perfil: {
      id: 'u1',
      nombre: 'A',
      rol: 'admin',
      activo: true,
      debe_cambiar_contrasena: true,
    },
  });
  expect(screen.getByText('CAMBIO_CONTRASENA')).toBeInTheDocument();
});

test('RF-01: admin accede a ruta protegida', () => {
  renderConEstado({
    ...base,
    sesion: { user: { id: 'u1' } } as EstadoSesion['sesion'],
    perfil: { id: 'u1', nombre: 'A', rol: 'admin', activo: true },
  });
  expect(screen.getByText('PRIVADA')).toBeInTheDocument();
});

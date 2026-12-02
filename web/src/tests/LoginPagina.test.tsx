// Pruebas de pantalla de login web.
// Capa: tests; valida validación y mensajes de LoginPagina (RF-01).

import { MemoryRouter } from 'react-router-dom';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { LoginPagina } from '../modules/auth/LoginPagina';
import type { EstadoSesion } from '../modules/auth/useSesion';

test('RF-01: muestra error de validación con correo inválido', async () => {
  const estado: EstadoSesion = { sesion: null, perfil: null, cargando: false, error: null };
  render(
    <MemoryRouter>
      <LoginPagina estado={estado} />
    </MemoryRouter>,
  );

  await userEvent.type(screen.getByLabelText('Correo'), 'correo-malo');
  await userEvent.type(screen.getByLabelText('Contraseña'), '123456');
  await userEvent.click(screen.getByRole('button', { name: 'Iniciar sesión' }));

  expect(await screen.findByText('Ingresa un correo válido')).toBeInTheDocument();
});

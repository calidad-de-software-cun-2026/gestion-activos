// Pruebas del layout del admin (diseño): menú en pantallas grandes y pequeñas.
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen, within } from '@testing-library/react';
import { MemoryRouter, Route, Routes } from 'react-router-dom';
import { describe, expect, it, vi } from 'vitest';
import { iniciales } from '../shared/layout/iniciales';

vi.mock('../modules/tickets/useTickets', () => ({
  useTickets: () => ({
    data: [
      { id: 't1', estado: 'abierto', tecnico_id: null },
      { id: 't2', estado: 'abierto', tecnico_id: null },
      { id: 't3', estado: 'asignado', tecnico_id: 'x' },
    ],
  }),
}));
vi.mock('../modules/auth/auth.api', () => ({ cerrarSesion: vi.fn() }));

describe('Layout del admin', () => {
  it('iniciales toma la primera letra del nombre y del último apellido', () => {
    expect(iniciales('Ana María Pérez')).toBe('AP');
    expect(iniciales(' tomás ')).toBe('T');
    expect(iniciales('')).toBe('?');
  });

  it('muestra los dos menús, marca la página activa y cuenta los tickets sin técnico', async () => {
    const { LayoutPrincipal } = await import('../shared/layout/LayoutPrincipal');
    render(
      <QueryClientProvider client={new QueryClient()}>
        <MemoryRouter initialEntries={['/tickets']}>
          <Routes>
            <Route
              element={
                <LayoutPrincipal
                  perfil={{ id: 'a', nombre: 'Ana Admin', rol: 'admin', activo: true } as never}
                />
              }
            >
              <Route path="/tickets" element={<p>contenido</p>} />
            </Route>
          </Routes>
        </MemoryRouter>
      </QueryClientProvider>,
    );
    const menus = screen.getAllByRole('navigation', { name: 'Menú principal' });
    expect(menus).toHaveLength(2);
    for (const menu of menus) {
      expect(within(menu).getByRole('link', { name: /Tickets/ })).toHaveAttribute(
        'aria-current',
        'page',
      );
      expect(within(menu).getByLabelText('2 tickets sin asignar')).toBeInTheDocument();
      expect(within(menu).queryByText('Próximamente')).not.toBeInTheDocument();
    }
    expect(screen.getByText('contenido')).toBeInTheDocument();
  });
});

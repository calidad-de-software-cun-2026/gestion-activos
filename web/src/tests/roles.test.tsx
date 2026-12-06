// Web del técnico y del empleado: reglas, rutas por rol y formulario de reporte (RF-01, RF-05, RF-07).
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter, Outlet, Route, Routes } from 'react-router-dom';
import { describe, expect, it, vi } from 'vitest';
import { inicioDeRol } from '../core/rutasPorRol';
import { RutaProtegida } from '../core/RutaProtegida';
import {
  siguienteEstadoTecnico,
  ticketsDelTecnico,
  validarFoto,
} from '../modules/tecnico/tecnico.reglas';
import { equiposReportables, validarReporte } from '../modules/empleado/empleado.reglas';
import { ProveedorToast } from '../shared/ui/toast';
import type { Ticket } from '../modules/tickets/tickets.api';
import type { Equipo } from '../modules/equipos/equipos.api';
import type { EstadoSesion } from '../modules/auth/useSesion';

const ticket = (p: Partial<Ticket>): Ticket =>
  ({
    id: 't',
    equipo_id: 'e',
    creado_por: 'emp',
    tecnico_id: 'tec',
    estado: 'asignado',
    prioridad: 'media',
    descripcion: 'No enciende',
    creado_en: '2026-12-01T10:00:00Z',
    actualizado_en: '2026-12-01T10:00:00Z',
    ...p,
  }) as Ticket;

const equipo = (p: Partial<Equipo>): Equipo =>
  ({ id: 'e1', codigo: 'EQ-0001', tipo: 'Portátil', estado: 'asignado', ...p }) as Equipo;

vi.mock('../modules/empleado/useEmpleado', () => ({
  useMisEquipos: () => ({
    data: [
      equipo({ id: 'e1', codigo: 'EQ-0001' }),
      equipo({ id: 'e5', codigo: 'EQ-0005', estado: 'dado_de_baja' }),
    ],
    isLoading: false,
  }),
  useCrearTicket: () => ({ mutateAsync: vi.fn(), isPending: false }),
}));

describe('Reglas del técnico (RF-07)', () => {
  it('solo avanza: asignado → en proceso → resuelto, y nunca cierra', () => {
    expect(siguienteEstadoTecnico('asignado')).toBe('en_proceso');
    expect(siguienteEstadoTecnico('en_proceso')).toBe('resuelto');
    expect(siguienteEstadoTecnico('resuelto')).toBeNull();
    expect(siguienteEstadoTecnico('cerrado')).toBeNull();
  });

  it('separa "Por atender" y "Resueltos" de los últimos 30 días, solo los suyos', () => {
    const ahora = new Date('2026-12-05T12:00:00Z');
    const lista = [
      ticket({ id: 'a', estado: 'en_proceso', creado_en: '2026-12-03T00:00:00Z' }),
      ticket({ id: 'b', estado: 'asignado', creado_en: '2026-12-01T00:00:00Z' }),
      ticket({ id: 'c', estado: 'resuelto', actualizado_en: '2026-12-04T00:00:00Z' }),
      ticket({ id: 'd', estado: 'cerrado', actualizado_en: '2026-10-01T00:00:00Z' }),
      ticket({ id: 'e', estado: 'asignado', tecnico_id: 'otro' }),
    ];
    expect(ticketsDelTecnico(lista, 'tec', 'pendientes', ahora).map((t) => t.id)).toEqual([
      'b',
      'a',
    ]);
    expect(ticketsDelTecnico(lista, 'tec', 'resueltos', ahora).map((t) => t.id)).toEqual(['c']);
  });

  it('valida las fotos: máximo 5, JPG o PNG y hasta 5 MB', () => {
    expect(validarFoto({ type: 'image/jpeg', size: 1000 }, 0)).toBeNull();
    expect(validarFoto({ type: 'image/png', size: 1000 }, 5)).toMatch(/5 fotos/);
    expect(validarFoto({ type: 'image/gif', size: 1000 }, 0)).toMatch(/JPG o PNG/);
    expect(validarFoto({ type: 'image/jpeg', size: 6 * 1024 * 1024 }, 0)).toMatch(/5 MB/);
  });
});

describe('Reglas del empleado (RF-05)', () => {
  it('pide equipo y al menos 10 caracteres; no ofrece equipos dados de baja', () => {
    expect(validarReporte('', 'La pantalla parpadea')).toMatch(/equipo/);
    expect(validarReporte('e1', 'No sirve')).toMatch(/10 caracteres/);
    expect(validarReporte('e1', 'La pantalla parpadea')).toBeNull();
    expect(
      equiposReportables([equipo({}), equipo({ id: 'x', estado: 'dado_de_baja' })]),
    ).toHaveLength(1);
  });
});

describe('Rutas por rol (RF-01)', () => {
  it('cada rol tiene su inicio en la web', () => {
    expect(inicioDeRol('admin')).toBe('/');
    expect(inicioDeRol('tecnico')).toBe('/tecnico/tickets');
    expect(inicioDeRol('empleado')).toBe('/empleado/equipos');
  });

  it('un técnico que abre una página del admin va a sus tickets', () => {
    const estado = {
      cargando: false,
      sesion: {},
      perfil: { id: 'tec', nombre: 'Tomás', rol: 'tecnico', activo: true },
    } as unknown as EstadoSesion;
    render(
      <MemoryRouter initialEntries={['/usuarios']}>
        <Routes>
          <Route element={<RutaProtegida estado={estado} rolesPermitidos={['admin']} />}>
            <Route path="/usuarios" element={<p>usuarios</p>} />
          </Route>
          <Route path="/tecnico/tickets" element={<p>mis tickets</p>} />
        </Routes>
      </MemoryRouter>,
    );
    expect(screen.getByText('mis tickets')).toBeInTheDocument();
  });
});

describe('Reportar falla en la web (RF-05)', () => {
  it('"Enviar reporte" se activa solo con equipo y 10 caracteres', async () => {
    const { ReportarFallaPagina } = await import('../modules/empleado/ReportarFallaPagina');
    const perfil = { id: 'emp', nombre: 'Elena Empleada', rol: 'empleado', activo: true };
    render(
      <QueryClientProvider client={new QueryClient()}>
        <ProveedorToast>
          <MemoryRouter initialEntries={['/empleado/reportar?equipo=e1']}>
            <Routes>
              <Route element={<Outlet context={perfil} />}>
                <Route path="/empleado/reportar" element={<ReportarFallaPagina />} />
              </Route>
            </Routes>
          </MemoryRouter>
        </ProveedorToast>
      </QueryClientProvider>,
    );
    // El equipo dado de baja no aparece en la lista.
    expect(screen.queryByRole('option', { name: /EQ-0005/ })).not.toBeInTheDocument();
    const boton = screen.getByRole('button', { name: 'Enviar reporte' });
    expect(boton).toBeDisabled();
    fireEvent.change(screen.getByLabelText('¿Qué pasa?'), { target: { value: 'No sirve' } });
    expect(boton).toBeDisabled();
    fireEvent.change(screen.getByLabelText('¿Qué pasa?'), {
      target: { value: 'La pantalla parpadea y se apaga' },
    });
    expect(boton).toBeEnabled();
  });
});

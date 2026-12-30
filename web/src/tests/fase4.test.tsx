// Pruebas de la Fase 4: dashboard (RF-11) e historial/mantenimientos (RF-09, RF-10).
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { ProveedorToast } from '../shared/ui/toast';
import type { ReactNode } from 'react';
import { describe, expect, it, vi } from 'vitest';
import {
  fechaHistorial,
  fechaLocalHoy,
  validarMantenimiento,
} from '../modules/mantenimientos/mantenimientos.reglas';
import { formatoHoras, periodoDesdeUrl } from '../modules/reportes/reportes.formato';
import type { ResumenReporte } from '../modules/reportes/reportes.api';
import type { EventoHistorial } from '../modules/mantenimientos/mantenimientos.api';

const RESUMEN: ResumenReporte = {
  dias: 30,
  tickets_por_estado: { abierto: 2, asignado: 1, en_proceso: 0, resuelto: 0, cerrado: 4 },
  equipos_por_estado: { disponible: 4, asignado: 2, en_mantenimiento: 1, dado_de_baja: 1 },
  pendientes_por_prioridad: { baja: 0, media: 3, alta: 0 },
  creados_en_periodo: 7,
  cerrados_en_periodo: 4,
  horas_promedio_cierre: null,
  mantenimientos_en_periodo: { preventivo: 1, correctivo: 2 },
  equipos_con_mas_tickets: [
    { id: 'e1', codigo: 'EQ-0001', tipo: 'Laptop', marca: null, modelo: null, total: 3 },
  ],
};

const HISTORIAL: EventoHistorial[] = [
  {
    fecha: '2026-12-01T15:00:00+00:00',
    origen: 'ticket',
    tipo: 'cerrado',
    titulo: 'No enciende la pantalla',
    detalle: 'Se cambió el cable',
    responsable: 'Tomás Técnico',
    referencia: 't1',
  },
  {
    fecha: '2026-11-25T00:00:00+00:00',
    origen: 'mantenimiento',
    tipo: 'preventivo',
    titulo: 'Mantenimiento preventivo',
    detalle: null,
    responsable: 'Teresa Técnica',
    referencia: 'm1',
  },
];

vi.mock('../modules/reportes/useResumen', () => ({
  useResumen: () => ({ data: RESUMEN, isLoading: false, error: null, refetch: vi.fn() }),
}));
vi.mock('../modules/mantenimientos/useMantenimientos', () => ({
  useHistorialEquipo: () => ({ data: HISTORIAL, isLoading: false, error: null }),
  useEliminarMantenimiento: () => ({ mutateAsync: vi.fn(), isPending: false }),
}));

function envolver(nodo: ReactNode) {
  const qc = new QueryClient();
  return render(
    <QueryClientProvider client={qc}>
      <ProveedorToast>
        <MemoryRouter>{nodo}</MemoryRouter>
      </ProveedorToast>
    </QueryClientProvider>,
  );
}

describe('Reglas de mantenimiento (RF-09)', () => {
  it('rechaza una fecha futura y observaciones de más de 1000 caracteres', () => {
    const base = { tecnicoId: 'x', observaciones: '', hoy: '2026-12-05' };
    expect(validarMantenimiento({ ...base, fecha: '2026-12-06' })).toMatch(/futura/);
    expect(
      validarMantenimiento({ ...base, fecha: '2026-12-05', observaciones: 'a'.repeat(1001) }),
    ).toMatch(/1000/);
    expect(validarMantenimiento({ ...base, fecha: '2026-12-05', tecnicoId: '' })).toMatch(
      /técnico/,
    );
    expect(validarMantenimiento({ ...base, fecha: '2026-12-05' })).toBeNull();
  });

  it('usa la fecha local, no la de UTC (7:30 p. m. en Colombia sigue siendo el mismo día)', () => {
    expect(fechaLocalHoy(new Date(2026, 11, 5, 19, 30))).toBe('2026-12-05');
  });

  it('no corre al día anterior la fecha de un mantenimiento', () => {
    expect(fechaHistorial('2026-11-25T00:00:00+00:00', 'mantenimiento')).toBe('25/11/2026');
  });
});

describe('Formato del dashboard (RF-11)', () => {
  it('muestra "—" sin cierres y acepta solo 7, 30 o 90 días', () => {
    expect(formatoHoras(null)).toBe('—');
    expect(formatoHoras(24)).toBe('1 día');
    expect(formatoHoras(36)).toBe('1,5 días');
    expect(formatoHoras(12)).toBe('0,5 días');
    expect(periodoDesdeUrl('90')).toBe(90);
    expect(periodoDesdeUrl('45')).toBe(30);
    expect(periodoDesdeUrl(null)).toBe(30);
  });

  it('el dashboard pinta los números del resumen y el periodo elegido', async () => {
    const { DashboardReportes } = await import('../modules/reportes/DashboardReportes');
    const alCambiar = vi.fn();
    envolver(<DashboardReportes dias={30} alCambiarDias={alCambiar} />);
    expect(screen.getByText('7')).toBeInTheDocument();
    expect(screen.getByText('—')).toBeInTheDocument();
    expect(screen.getByText('EQ-0001')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: '30 días' })).toHaveAttribute('aria-pressed', 'true');
    fireEvent.click(screen.getByRole('button', { name: '90 días' }));
    expect(alCambiar).toHaveBeenCalledWith(90);
  });
});

describe('Historial del equipo (RF-10)', () => {
  it('filtra entre todo, mantenimientos y tickets', async () => {
    const { HistorialEquipo } = await import('../modules/mantenimientos/HistorialEquipo');
    envolver(<HistorialEquipo equipoId="e1" esAdmin />);
    expect(screen.getByText('No enciende la pantalla')).toBeInTheDocument();
    expect(screen.getByText('Mantenimiento preventivo')).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Mantenimientos' }));
    expect(screen.queryByText('No enciende la pantalla')).not.toBeInTheDocument();
    expect(screen.getByRole('menuitem', { name: 'Editar', hidden: true })).toBeInTheDocument();

    fireEvent.click(screen.getByRole('button', { name: 'Tickets' }));
    expect(screen.queryByText('Mantenimiento preventivo')).not.toBeInTheDocument();
    expect(screen.getByRole('link')).toHaveAttribute('href', '/tickets/t1');
  });
});

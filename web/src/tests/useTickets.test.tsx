import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import type { ReactNode } from 'react';

const contarResumenAdmin = vi.fn().mockResolvedValue({
  sinAsignar: 1,
  enProceso: 2,
  resueltosPorCerrar: 3,
});
const listarTicketsDeEmpleado = vi.fn().mockResolvedValue([]);
const listarTicketsDeTecnico = vi.fn().mockResolvedValue([]);
const removeChannel = vi.fn();
const subscribe = vi.fn();
const on = vi.fn().mockReturnValue({ subscribe });
vi.mock('../core/supabase', () => ({
  supabase: {
    channel: vi.fn().mockReturnValue({ on, removeChannel }),
    removeChannel: (...args: unknown[]) => removeChannel(...args),
  },
}));

vi.mock('../modules/tickets/tickets.api', () => ({
  listarTickets: vi.fn().mockResolvedValue([]),
  listarTodosLosTickets: vi.fn().mockResolvedValue([]),
  contarTicketsPendientes: vi.fn().mockResolvedValue(0),
  contarResumenAdmin,
  listarTicketsDeEmpleado,
  listarTicketsDeTecnico,
  contarTicketsDeEmpleadoEnCurso: vi.fn().mockResolvedValue(0),
}));

describe('useTickets con Realtime', () => {
  it('se suscribe al canal de Realtime', async () => {
    const { useTickets } = await import('../modules/tickets/useTickets');
    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const wrapper = ({ children }: { children: ReactNode }) => (
      <QueryClientProvider client={qc}>{children}</QueryClientProvider>
    );

    renderHook(() => useTickets(), { wrapper });
    await waitFor(() => expect(on).toHaveBeenCalled());
  });

  it('usa conteos y listados filtrados por servidor', async () => {
    const { useContadorTicketsEmpleado, useResumenAdmin, useTicketsEmpleado, useTicketsTecnico } =
      await import('../modules/tickets/useTickets');
    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const wrapper = ({ children }: { children: ReactNode }) => (
      <QueryClientProvider client={qc}>{children}</QueryClientProvider>
    );

    renderHook(() => useResumenAdmin(), { wrapper });
    renderHook(() => useTicketsEmpleado('u-1', 'cerrados'), { wrapper });
    renderHook(() => useContadorTicketsEmpleado('u-1'), { wrapper });
    renderHook(() => useTicketsTecnico('t-1', 'resueltos'), { wrapper });

    await waitFor(() => expect(contarResumenAdmin).toHaveBeenCalled());
    await waitFor(() => expect(listarTicketsDeEmpleado).toHaveBeenCalledWith('u-1', 'cerrados'));
    await waitFor(() => expect(listarTicketsDeTecnico).toHaveBeenCalledWith('t-1', 'resueltos'));
  });
});

import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import type { ReactNode } from 'react';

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
});

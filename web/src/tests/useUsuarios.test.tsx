import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import { describe, expect, it, vi } from 'vitest';
import type { ReactNode } from 'react';

const desactivarUsuario = vi.fn().mockResolvedValue({ ok: true });
vi.mock('../modules/usuarios/usuarios.api', () => ({
  listarUsuarios: vi.fn().mockResolvedValue([]),
  crearUsuario: vi.fn(),
  actualizarUsuario: vi.fn(),
  desactivarUsuario: (...args: unknown[]) => desactivarUsuario(...args),
  activarUsuario: vi.fn(),
}));

describe('useUsuarios', () => {
  it('al desactivar invalida la caché de [usuarios]', async () => {
    const { useDesactivarUsuario } = await import('../modules/usuarios/useUsuarios');
    const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const invalidate = vi.spyOn(qc, 'invalidateQueries');
    const wrapper = ({ children }: { children: ReactNode }) => (
      <QueryClientProvider client={qc}>{children}</QueryClientProvider>
    );

    const { result } = renderHook(() => useDesactivarUsuario(), { wrapper });
    result.current.mutate('u1');
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(invalidate).toHaveBeenCalledWith({ queryKey: ['usuarios'] });
  });
});

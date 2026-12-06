// El cliente del backend muestra errores claros en español.
import { describe, expect, it, vi } from 'vitest';

vi.mock('../core/supabase', () => ({
  supabase: { auth: { getSession: async () => ({ data: { session: null } }) } },
}));

describe('llamarApi', () => {
  it('sin conexión no muestra "Failed to fetch" sino un mensaje en español', async () => {
    vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new TypeError('Failed to fetch')));
    const { llamarApi, SIN_CONEXION } = await import('../core/api');
    await expect(llamarApi('/reportes/resumen')).rejects.toThrow(SIN_CONEXION);
    vi.unstubAllGlobals();
  });
});

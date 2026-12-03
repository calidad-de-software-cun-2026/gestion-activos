import { describe, expect, it, vi, beforeEach } from 'vitest';

const insert = vi.fn();
const select = vi.fn();
const single = vi.fn();
const from = vi.fn();

vi.mock('../core/supabase', () => ({
  supabase: { from: (...args: unknown[]) => from(...args) },
}));

describe('equipos.api', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    single.mockResolvedValue({ data: { id: '1', codigo: 'EQ-0001' }, error: null });
    select.mockReturnValue({ single });
    insert.mockReturnValue({ select });
    from.mockReturnValue({ insert });
  });

  it('crear equipo no envía codigo', async () => {
    const { crearEquipo } = await import('../modules/equipos/equipos.api');
    await crearEquipo({
      tipo: 'Portátil',
      marca: 'Dell',
      modelo: '',
      serial: '',
      ubicacion: 'Oficina',
    });
    expect(insert).toHaveBeenCalledTimes(1);
    const payload = insert.mock.calls[0][0];
    expect(payload).not.toHaveProperty('codigo');
    expect(payload.tipo).toBe('Portátil');
  });
});

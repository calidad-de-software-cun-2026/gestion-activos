// Pruebas del hook de sesión web.
// Capa: tests; verifica RF-01 (renovación de token y cuenta desactivada) sin red.

import { act, renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { Session } from '@supabase/supabase-js';

type Callback = (evento: string, sesion: Session | null) => void;
let emitir: Callback = () => {};

vi.mock('../core/supabase', () => ({
  supabase: {
    auth: {
      onAuthStateChange: (cb: Callback) => {
        emitir = cb;
        return { data: { subscription: { unsubscribe: vi.fn() } } };
      },
    },
  },
}));

const obtenerPerfil = vi.fn();
const cerrarSesion = vi.fn();
vi.mock('../modules/auth/auth.api', () => ({
  obtenerPerfil: (...args: unknown[]) => obtenerPerfil(...args),
  cerrarSesion: () => cerrarSesion(),
}));

import { useSesion } from '../modules/auth/useSesion';

const sesionDe = (id: string) => ({ user: { id } }) as unknown as Session;
const admin = { id: 'u-1', nombre: 'Ana', rol: 'admin', activo: true };

describe('useSesion', () => {
  beforeEach(() => {
    obtenerPerfil.mockReset();
    cerrarSesion.mockReset();
  });

  it('RF-01: renovar el token no recarga el perfil ni vuelve a "cargando"', async () => {
    obtenerPerfil.mockResolvedValue(admin);
    const { result } = renderHook(() => useSesion());

    act(() => emitir('INITIAL_SESSION', sesionDe('u-1')));
    await waitFor(() => expect(result.current.perfil?.nombre).toBe('Ana'));

    act(() => emitir('TOKEN_REFRESHED', sesionDe('u-1')));
    await new Promise((r) => setTimeout(r, 10));

    expect(obtenerPerfil).toHaveBeenCalledTimes(1);
    expect(result.current.cargando).toBe(false);
    expect(result.current.perfil?.nombre).toBe('Ana');
  });

  it('RF-01: cuenta desactivada cierra sesión y conserva el aviso', async () => {
    obtenerPerfil.mockResolvedValue(null);
    cerrarSesion.mockImplementation(async () => emitir('SIGNED_OUT', null));
    const { result } = renderHook(() => useSesion());

    act(() => emitir('SIGNED_IN', sesionDe('u-2')));

    await waitFor(() => expect(result.current.error).toMatch(/desactivada/));
    expect(cerrarSesion).toHaveBeenCalledTimes(1);
    expect(result.current.sesion).toBeNull();
    expect(result.current.cargando).toBe(false);
  });
});

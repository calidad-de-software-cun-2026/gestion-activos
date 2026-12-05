// Toast simple. Capa: shared/ui; muestra errores/éxitos de negocio.
import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from 'react';

type Toast = { id: number; mensaje: string; tipo: 'error' | 'exito' };
type Ctx = { notificarError: (m: string) => void; notificarExito: (m: string) => void };
const ToastContext = createContext<Ctx | null>(null);

/** Proveedor de toasts. Usado por app web. */
export function ProveedorToast({ children }: { children: ReactNode }) {
  const [toasts, setToasts] = useState<Toast[]>([]);
  const push = useCallback((mensaje: string, tipo: Toast['tipo']) => {
    const id = Date.now() + Math.random();
    setToasts((t) => [...t, { id, mensaje, tipo }]);
    setTimeout(() => setToasts((t) => t.filter((x) => x.id !== id)), 4500);
  }, []);
  const value = useMemo<Ctx>(
    () => ({ notificarError: (m) => push(m, 'error'), notificarExito: (m) => push(m, 'exito') }),
    [push],
  );
  return (
    <ToastContext.Provider value={value}>
      {children}
      <div className="fixed right-4 top-4 z-50 flex w-[360px] max-w-[calc(100vw-2rem)] flex-col gap-2 no-imprimir">
        {toasts.map((t) => (
          <div
            key={t.id}
            role="status"
            className={`rounded-control border px-4 py-3 text-[14px] shadow-sm ${t.tipo === 'error' ? 'border-error bg-[#fef2f2] text-error' : 'border-[#bbf7d0] bg-[#f0fdf4] text-[#15803d]'}`}
          >
            {t.mensaje}
          </div>
        ))}
      </div>
    </ToastContext.Provider>
  );
}

/** Hook de toasts. Usado por módulos web. */
/* eslint-disable react-refresh/only-export-components */
export function useToast() {
  const ctx = useContext(ToastContext);
  if (!ctx) throw new Error('useToast debe usarse dentro de ProveedorToast');
  return ctx;
}

// Pantalla de acceso denegado.
// Capa: módulo auth/presentación; usada por ruta /sin-acceso (RF-01).

import { useNavigate } from 'react-router-dom';
import { cerrarSesion } from './auth.api';
import type { EstadoSesion } from './useSesion';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';

/** Informa falta de acceso y permite cerrar sesión. Usada por usuarios no admin (RF-01). */
export function SinAccesoPagina({ estado }: { estado: EstadoSesion }) {
  const navigate = useNavigate();

  const salir = async () => {
    await cerrarSesion();
    navigate('/login', { replace: true });
  };

  const mensaje =
    estado.error ?? 'Esta aplicación es solo para administradores. Usa la app móvil.';

  return (
    <div className="flex min-h-screen items-center justify-center bg-[var(--fondo-pagina)] px-4">
      <Card className="w-full max-w-[400px] p-8">
        <h1 className="text-[length:var(--tamano-20)] font-[var(--peso-semibold)] text-[var(--texto)]">
          Sin acceso
        </h1>
        <p className="mt-2 text-[length:var(--tamano-14)] text-[var(--texto-secundario)]">
          {mensaje}
        </p>
        <Button className="mt-6 w-full" variante="secundario" onClick={salir}>
          Cerrar sesión
        </Button>
      </Card>
    </div>
  );
}

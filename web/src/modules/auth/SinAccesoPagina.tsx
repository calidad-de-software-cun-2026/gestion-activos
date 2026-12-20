// Pantalla de acceso denegado.
// Capa: módulo auth/presentación; usada por ruta /sin-acceso (RF-01).

import { useNavigate } from 'react-router-dom';
import { cerrarSesion } from './auth.api';
import type { EstadoSesion } from './useSesion';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';

/** Informa falta de acceso y permite cerrar sesión. Usada cuando el perfil no se puede cargar (RF-01). */
export function SinAccesoPagina({ estado }: { estado: EstadoSesion }) {
  const navigate = useNavigate();

  const salir = async () => {
    try {
      await cerrarSesion();
    } catch {
      // Navegamos igual: el estado de auth local se limpia al recibir el evento.
    } finally {
      navigate('/login', { replace: true });
    }
  };

  const mensaje = estado.error ?? 'Tu cuenta no tiene acceso a esta página.';

  return (
    <div className="flex min-h-screen items-center justify-center bg-fondo-pagina px-4">
      <Card className="w-full max-w-[400px] p-8">
        <h1 className="text-[20px] font-semibold text-texto">Sin acceso</h1>
        <p className="mt-2 text-[14px] text-texto-secundario">{mensaje}</p>
        <Button className="mt-6 w-full" variante="secundario" onClick={salir}>
          Cerrar sesión
        </Button>
      </Card>
    </div>
  );
}

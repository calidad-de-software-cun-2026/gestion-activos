// Pantalla de inicio de sesión web.
// Capa: módulo auth/presentación; usada en ruta /login (RF-01).

import { useState } from 'react';
import { Navigate, useLocation, useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { z } from 'zod';
import { zodResolver } from '@hookform/resolvers/zod';
import { iniciarSesion } from './auth.api';
import type { EstadoSesion } from './useSesion';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';

const esquemaLogin = z.object({
  correo: z.string().email('Ingresa un correo válido'),
  contrasena: z.string().min(1, 'La contraseña es obligatoria'),
});

type DatosLogin = z.infer<typeof esquemaLogin>;

/** Muestra formulario de login para administradores. Usada por ruta /login (RF-01). */
export function LoginPagina({ estado }: { estado: EstadoSesion }) {
  const navigate = useNavigate();
  const location = useLocation();
  const [errorGeneral, setErrorGeneral] = useState<string | null>(
    (location.state as { error?: string } | null)?.error ?? null,
  );
  const {
    register,
    handleSubmit,
    formState: { errors, isSubmitting },
  } = useForm<DatosLogin>({ resolver: zodResolver(esquemaLogin) });

  if (estado.sesion && estado.perfil?.rol === 'admin') return <Navigate to="/" replace />;
  if (estado.sesion && estado.perfil && estado.perfil.rol !== 'admin') {
    return <Navigate to="/sin-acceso" replace />;
  }

  const onSubmit = async (datos: DatosLogin) => {
    setErrorGeneral(null);
    try {
      await iniciarSesion(datos.correo, datos.contrasena);
      navigate('/', { replace: true });
    } catch {
      setErrorGeneral('Correo o contraseña incorrectos');
    }
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-[var(--fondo-pagina)] px-4">
      <Card className="w-full max-w-[400px] p-8">
        <div className="mb-6">
          <h1
            className="text-[length:var(--tamano-20)] font-[var(--peso-semibold)] text-[var(--texto)]"
            style={{ letterSpacing: '-0.01em' }}
          >
            Gestión de Activos
          </h1>
          <p className="mt-1 text-[length:var(--tamano-14)] text-[var(--texto-secundario)]">
            Panel del administrador
          </p>
        </div>

        <form className="space-y-4" onSubmit={handleSubmit(onSubmit)} noValidate>
          <div>
            <Label htmlFor="correo">Correo</Label>
            <Input id="correo" type="email" autoComplete="email" {...register('correo')} />
            {errors.correo && (
              <p className="mt-1 text-[length:var(--tamano-12)] text-[var(--error)]">
                {errors.correo.message}
              </p>
            )}
          </div>

          <div>
            <Label htmlFor="contrasena">Contraseña</Label>
            <Input
              id="contrasena"
              type="password"
              autoComplete="current-password"
              {...register('contrasena')}
            />
            {errors.contrasena && (
              <p className="mt-1 text-[length:var(--tamano-12)] text-[var(--error)]">
                {errors.contrasena.message}
              </p>
            )}
          </div>

          {(errorGeneral ?? estado.error) && (
            <p role="alert" className="text-[length:var(--tamano-14)] text-[var(--error)]">
              {errorGeneral ?? estado.error}
            </p>
          )}

          <Button type="submit" className="w-full" disabled={isSubmitting}>
            {isSubmitting ? 'Ingresando...' : 'Iniciar sesión'}
          </Button>
        </form>
      </Card>
    </div>
  );
}

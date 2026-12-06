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
import { Boxes } from 'lucide-react';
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
    <div className="flex min-h-screen items-center justify-center bg-gradient-to-b from-primario-suave to-fondo-pagina px-4">
      <Card className="entrar w-full max-w-[420px] p-8 shadow-[0_8px_24px_rgba(17,24,39,0.08)] sm:p-10">
        <div className="mb-8">
          <div className="flex h-12 w-12 items-center justify-center rounded-[14px] bg-gradient-to-br from-primario to-primario-hover text-white shadow-[0_6px_16px_rgba(37,99,235,0.3)]">
            <Boxes size={24} aria-hidden />
          </div>
          <h1 className="mt-6 text-[26px] font-semibold text-texto">Gestión de Activos</h1>
          <p className="mt-2 text-[14px] text-texto-secundario">Inventario de equipos y soporte técnico</p>
        </div>

        <form className="space-y-4" onSubmit={handleSubmit(onSubmit)} noValidate>
          <div>
            <Label htmlFor="correo">Correo</Label>
            <Input id="correo" type="email" autoComplete="email" {...register('correo')} />
            {errors.correo && (
              <p className="mt-1 text-[12px] text-error">{errors.correo.message}</p>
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
              <p className="mt-1 text-[12px] text-error">{errors.contrasena.message}</p>
            )}
          </div>

          {(errorGeneral ?? estado.error) && (
            <p role="alert" className="text-[14px] text-error">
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

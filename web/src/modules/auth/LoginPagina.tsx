// Pantalla de inicio de sesión web.
// Capa: módulo auth/presentación; usada en ruta /login (RF-01).

import { useState } from 'react';
import { Navigate, useLocation, useNavigate } from 'react-router-dom';
import { useForm } from 'react-hook-form';
import { z } from 'zod';
import { zodResolver } from '@hookform/resolvers/zod';
import { AlertCircle, ArrowRight, Eye, EyeOff, Loader2 } from 'lucide-react';
import { iniciarSesion } from './auth.api';
import { inicioDeRol } from '../../core/rutasPorRol';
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
  const [mostrarContrasena, setMostrarContrasena] = useState(false);
  const {
    register,
    handleSubmit,
    formState: { errors, isSubmitting },
  } = useForm<DatosLogin>({ resolver: zodResolver(esquemaLogin) });

  if (estado.sesion && estado.perfil) {
    return <Navigate to={inicioDeRol(estado.perfil.rol)} replace />;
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

  const mensajeError = errorGeneral ?? estado.error;

  return (
    <div className="flex min-h-screen items-center justify-center bg-fondo-pagina px-4">
      <Card className="entrar w-full max-w-[420px] p-8 sm:p-10">
        <div className="mb-8">
          <img
            src="/cundesk.jpg"
            alt="CunDesk"
            className="h-12 w-12 rounded-[14px] object-cover shadow-[0_2px_8px_rgba(17,24,39,0.08)]"
          />
          <h1 className="mt-6 text-[26px] font-semibold text-texto">CunDesk</h1>
          <p className="mt-2 text-[14px] text-texto-secundario">
            Inventario de equipos y soporte técnico
          </p>
        </div>

        <form className="space-y-4" onSubmit={handleSubmit(onSubmit)} noValidate>
          <div>
            <Label htmlFor="correo">Correo</Label>
            <Input id="correo" type="email" autoComplete="email" {...register('correo')} />
            {errors.correo && (
              <p className="mt-1 flex items-center gap-1.5 text-[12px] text-error">
                <AlertCircle size={13} aria-hidden />
                {errors.correo.message}
              </p>
            )}
          </div>

          <div>
            <Label htmlFor="contrasena">Contraseña</Label>
            <div className="relative">
              <Input
                id="contrasena"
                type={mostrarContrasena ? 'text' : 'password'}
                autoComplete="current-password"
                className="pr-10"
                {...register('contrasena')}
              />
              <button
                type="button"
                onClick={() => setMostrarContrasena((v) => !v)}
                aria-label={mostrarContrasena ? 'Ocultar contraseña' : 'Mostrar contraseña'}
                className="absolute inset-y-0 right-0 flex w-10 items-center justify-center text-texto-secundario transition-colors duration-[180ms] hover:text-texto"
              >
                {mostrarContrasena ? (
                  <EyeOff size={16} aria-hidden />
                ) : (
                  <Eye size={16} aria-hidden />
                )}
              </button>
            </div>
            {errors.contrasena && (
              <p className="mt-1 flex items-center gap-1.5 text-[12px] text-error">
                <AlertCircle size={13} aria-hidden />
                {errors.contrasena.message}
              </p>
            )}
          </div>

          {mensajeError && (
            <p
              role="alert"
              className="flex items-center gap-2 rounded-control border border-error/30 bg-[#fef2f2] px-3 py-2 text-[14px] text-error"
            >
              <AlertCircle size={16} aria-hidden />
              {mensajeError}
            </p>
          )}

          <Button type="submit" className="w-full" disabled={isSubmitting}>
            {isSubmitting ? (
              <>
                <Loader2 size={16} className="animate-spin" aria-hidden />
                Ingresando...
              </>
            ) : (
              <>
                Iniciar sesión
                <ArrowRight size={16} aria-hidden />
              </>
            )}
          </Button>
        </form>
      </Card>
    </div>
  );
}

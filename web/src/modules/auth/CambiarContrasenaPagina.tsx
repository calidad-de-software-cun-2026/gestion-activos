// Pantalla de cambio de contraseña obligatorio al primer ingreso.
// Capa: módulo auth/presentación; usada en /cambiar-contrasena.
import { useState } from 'react';
import { useForm } from 'react-hook-form';
import { z } from 'zod';
import { zodResolver } from '@hookform/resolvers/zod';
import { AlertCircle,  Eye, EyeOff, Loader2 } from 'lucide-react';
import { cambiarContrasena, cerrarSesion, iniciarSesion } from './auth.api';
import { inicioDeRol } from '../../core/rutasPorRol';
import type { EstadoSesion } from './useSesion';
import { Button } from '../../shared/ui/button';
import { Card } from '../../shared/ui/card';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import {
  IndicadorContrasena,
  contrasenaEsValida,
} from '../../shared/ui/IndicadorContrasena';

// La validación real de requisitos la hace contrasenaEsValida(); zod solo comprueba
// la longitud mínima para dar un mensaje claro antes de que el usuario escriba más.
const esquema = z
  .object({
    nueva: z
      .string()
      .min(12, 'Usa al menos 12 caracteres')
      .max(128, 'La contraseña no puede superar 128 caracteres')
      .refine(contrasenaEsValida, {
        message: 'La contraseña no cumple todos los requisitos de seguridad',
      }),
    repetir: z.string().min(1, 'Repite la contraseña'),
  })
  .refine((d) => d.nueva === d.repetir, {
    path: ['repetir'],
    message: 'Las contraseñas no coinciden',
  });

type Datos = z.infer<typeof esquema>;

/** Obliga a definir una contraseña propia antes de entrar. Usada por RutaProtegida. */
export function CambiarContrasenaPagina({ estado }: { estado: EstadoSesion }) {
  const [errorGeneral, setErrorGeneral] = useState<string | null>(null);
  const [verNueva, setVerNueva] = useState(false);
  const [verRepetir, setVerRepetir] = useState(false);

  const {
    register,
    handleSubmit,
    watch,
    formState: { errors, isSubmitting },
  } = useForm<Datos>({ resolver: zodResolver(esquema) });

  // Observa el campo en tiempo real para alimentar el indicador.
  const valorNueva = watch('nueva') ?? '';

  const perfil = estado.perfil;
  if (!perfil) return null;

  const onSubmit = async (datos: Datos) => {
    setErrorGeneral(null);
    try {
      await cambiarContrasena(perfil.id, datos.nueva);
      const correo = estado.sesion?.user.email;
      if (!correo) {
        await cerrarSesion().catch(() => {});
        window.location.assign('/login');
        return;
      }
      try {
        await iniciarSesion(correo, datos.nueva);
      } catch {
        await cerrarSesion().catch(() => {});
        window.location.assign('/login');
        return;
      }
      // Recarga completa: vuelve a cargar el perfil ya sin la marca pendiente.
      window.location.assign(inicioDeRol(perfil.rol));
    } catch (e) {
      setErrorGeneral(
        e instanceof Error ? e.message : 'No se pudo cambiar la contraseña. Intenta de nuevo.',
      );
    }
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-gradient-to-b from-primario-suave to-fondo-pagina px-4">
      <Card className="entrar w-full max-w-[420px] p-8 shadow-[0_8px_24px_rgba(17,24,39,0.08)] sm:p-10">
        <div className="mb-8">
          <img
            src="/cundesk.jpg"
            alt="CunDesk"
            className="h-12 w-12 rounded-[14px] object-cover shadow-[0_2px_8px_rgba(17,24,39,0.08)]"
          />
          <h1 className="mt-6 text-[26px] font-semibold text-texto">Cambia tu contraseña</h1>
          <p className="mt-2 text-[14px] text-texto-secundario">
            Es tu primer ingreso. Define una contraseña propia para continuar.
          </p>
        </div>

        <form className="space-y-4" onSubmit={handleSubmit(onSubmit)} noValidate>
          {/* Campo contraseña nueva */}
          <div>
            <Label htmlFor="nueva">Contraseña nueva</Label>
            <div className="relative">
              <Input
                id="nueva"
                type={verNueva ? 'text' : 'password'}
                autoComplete="new-password"
                className="pr-10"
                aria-describedby="nueva-indicador"
                {...register('nueva')}
              />
              <button
                type="button"
                onClick={() => setVerNueva((v) => !v)}
                aria-label={verNueva ? 'Ocultar contraseña' : 'Mostrar contraseña'}
                className="absolute inset-y-0 right-0 flex w-10 items-center justify-center text-texto-secundario transition-colors duration-[180ms] hover:text-texto"
              >
                {verNueva ? <EyeOff size={16} aria-hidden /> : <Eye size={16} aria-hidden />}
              </button>
            </div>

            {/* Indicador de requisitos — aparece en cuanto el usuario escribe */}
            <div id="nueva-indicador">
              <IndicadorContrasena contrasena={valorNueva} />
            </div>

            {errors.nueva && (
              <p className="mt-1 flex items-center gap-1.5 text-[12px] text-error" role="alert">
                <AlertCircle size={12} aria-hidden />
                {errors.nueva.message}
              </p>
            )}
          </div>

          {/* Campo repetir contraseña */}
          <div>
            <Label htmlFor="repetir">Repite la contraseña</Label>
            <div className="relative">
              <Input
                id="repetir"
                type={verRepetir ? 'text' : 'password'}
                autoComplete="new-password"
                className="pr-10"
                {...register('repetir')}
              />
              <button
                type="button"
                onClick={() => setVerRepetir((v) => !v)}
                aria-label={verRepetir ? 'Ocultar contraseña' : 'Mostrar contraseña'}
                className="absolute inset-y-0 right-0 flex w-10 items-center justify-center text-texto-secundario transition-colors duration-[180ms] hover:text-texto"
              >
                {verRepetir ? <EyeOff size={16} aria-hidden /> : <Eye size={16} aria-hidden />}
              </button>
            </div>
            {errors.repetir && (
              <p className="mt-1 flex items-center gap-1.5 text-[12px] text-error" role="alert">
                <AlertCircle size={12} aria-hidden />
                {errors.repetir.message}
              </p>
            )}
          </div>

          {errorGeneral && (
            <p
              role="alert"
              className="flex items-center gap-2 rounded-control border border-error/30 bg-[#fef2f2] px-3 py-2 text-[14px] text-error"
            >
              <AlertCircle size={16} aria-hidden />
              {errorGeneral}
            </p>
          )}

          <Button type="submit" className="w-full" disabled={isSubmitting}>
            {isSubmitting ? (
              <>
                <Loader2 size={16} className="animate-spin" aria-hidden />
                Guardando...
              </>
            ) : (
              'Guardar contraseña'
            )}
          </Button>
        </form>
      </Card>
    </div>
  );
}

// Diálogo para restablecer contraseña de un usuario. Capa: módulo usuarios/presentación (RF-02).
import { useState } from 'react';
import { Button } from '../../shared/ui/button';
import { Dialogo } from '../../shared/ui/dialogo';
import { Input } from '../../shared/ui/input';
import { Label } from '../../shared/ui/label';
import { useToast } from '../../shared/ui/toast';
import { useRestablecerContrasena } from './useUsuarios';
import type { Usuario } from './usuarios.api';

/**
 * Flujo de dos pasos: confirmación → muestra contraseña temporal generada.
 * Usado por UsuariosPagina cuando el admin pulsa "Restablecer clave".
 */
export function DialogoRestablecerContrasena({
  usuario,
  onCerrar,
}: {
  usuario: Usuario;
  onCerrar: () => void;
}) {
  const restablecer = useRestablecerContrasena();
  const toast = useToast();
  const [contrasenaTemporal, setContrasenaTemporal] = useState<string | null>(null);
  const [copiado, setCopiado] = useState(false);

  const confirmar = async () => {
    try {
      const resultado = await restablecer.mutateAsync(usuario.id);
      setContrasenaTemporal(resultado.contrasena_temporal);
    } catch (e) {
      toast.notificarError(e instanceof Error ? e.message : 'Error al restablecer la contraseña');
    }
  };

  const copiar = async () => {
    if (!contrasenaTemporal) return;
    try {
      await navigator.clipboard.writeText(contrasenaTemporal);
      setCopiado(true);
      setTimeout(() => setCopiado(false), 2000);
    } catch {
      toast.notificarError('No se pudo copiar al portapapeles');
    }
  };

  return (
    <Dialogo
      abierto
      titulo="Restablecer contraseña"
      onCerrar={contrasenaTemporal ? onCerrar : () => !restablecer.isPending && onCerrar()}
    >
      {contrasenaTemporal === null ? (
        // Paso 1: confirmación
        <div className="space-y-4">
          <p className="text-[14px] text-texto">
            ¿Restablecer la contraseña de{' '}
            <span className="font-semibold">{usuario.nombre}</span>? Se generará una contraseña
            temporal que deberás comunicarle.
          </p>
          <div className="flex justify-end gap-2 pt-2">
            <Button variante="secundario" onClick={onCerrar} disabled={restablecer.isPending}>
              Cancelar
            </Button>
            <Button onClick={confirmar} disabled={restablecer.isPending}>
              {restablecer.isPending ? 'Restableciendo…' : 'Restablecer'}
            </Button>
          </div>
        </div>
      ) : (
        // Paso 2: muestra contraseña temporal
        <div className="space-y-4">
          <p className="text-[14px] text-texto-secundario">
            Comunica esta contraseña al usuario. Al ingresar, el sistema le pedirá cambiarla.
          </p>
          <div>
            <Label htmlFor="contrasena-temporal">Contraseña temporal</Label>
            <div className="flex gap-2">
              <Input
                id="contrasena-temporal"
                readOnly
                value={contrasenaTemporal}
                className="font-mono"
              />
              <Button variante="secundario" type="button" onClick={copiar}>
                {copiado ? 'Copiado' : 'Copiar'}
              </Button>
            </div>
          </div>
          <div className="flex justify-end pt-2">
            <Button onClick={onCerrar}>Cerrar</Button>
          </div>
        </div>
      )}
    </Dialogo>
  );
}

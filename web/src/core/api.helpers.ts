/**
 * Utilidades para el manejo de errores en el frontend.
 * Capa: core/infraestructura.
 */

/**
 * Extrae un mensaje de error legible de un objeto de error de Supabase o desconocido.
 * @param error El error capturado.
 * @param respaldo Mensaje por defecto si no se encuentra uno en el error.
 */
export function extraerMensaje(error: unknown, respaldo: string): string {
  if (error && typeof error === 'object') {
    const { code, message } = error as { code?: unknown; message?: unknown };
    if (code === 'P0001' && typeof message === 'string' && message.trim()) {
      return message;
    }
  }
  if (error instanceof Error && !('code' in error) && error.message.trim()) {
    return error.message;
  }
  return respaldo;
}

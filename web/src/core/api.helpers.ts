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
  if (error && typeof error === 'object' && 'message' in error) {
    return String((error as { message: string }).message);
  }
  if (typeof error === 'string') {
    return error;
  }
  return respaldo;
}

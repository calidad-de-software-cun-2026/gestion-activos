import { describe, expect, it } from 'vitest';
import { z } from 'zod';

const crearSchema = z.object({
  nombre: z.string().trim().min(1, 'Nombre requerido'),
  correo: z.string().trim().email('Correo inválido'),
  rol: z.enum(['admin', 'tecnico', 'empleado']),
  contrasena: z.string().min(8, 'La contraseña debe tener al menos 8 caracteres'),
});

describe('formulario nuevo usuario', () => {
  it('rechaza contraseña corta y correo inválido', () => {
    const r = crearSchema.safeParse({
      nombre: 'Ana',
      correo: 'malo',
      rol: 'empleado',
      contrasena: '123',
    });
    expect(r.success).toBe(false);
    if (!r.success) {
      const msgs = r.error.issues.map((i) => i.message);
      expect(msgs).toContain('Correo inválido');
      expect(msgs).toContain('La contraseña debe tener al menos 8 caracteres');
    }
  });
});

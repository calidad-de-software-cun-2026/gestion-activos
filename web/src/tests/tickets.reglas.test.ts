import { describe, expect, it } from 'vitest';
import { accionesAdmin } from '../modules/tickets/tickets.reglas';

describe('tickets.reglas', () => {
  it('accionesAdmin devuelve acciones correctas por estado y vacío en cerrado', () => {
    expect(accionesAdmin('abierto').map((a) => a.clave)).toEqual(['asignar', 'descartar']);
    expect(accionesAdmin('asignado').map((a) => a.clave)).toEqual(['reasignar']);
    expect(accionesAdmin('en_proceso').map((a) => a.clave)).toEqual(['reasignar']);
    expect(accionesAdmin('resuelto').map((a) => a.clave)).toEqual(['devolver', 'cerrar']);
    expect(accionesAdmin('cerrado')).toEqual([]);
  });
});

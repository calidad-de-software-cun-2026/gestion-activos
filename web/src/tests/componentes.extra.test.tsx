import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { IndicadorPrioridad } from '../shared/ui/badge';
import { TablaDatos } from '../shared/ui/tabla';
import { accionesAdmin } from '../modules/tickets/tickets.reglas';

describe('Componentes y reglas adicionales', () => {
  it('IndicadorPrioridad pinta las 3 prioridades', () => {
    const { rerender } = render(<IndicadorPrioridad prioridad="baja" />);
    expect(screen.getByText('Baja')).toBeInTheDocument();
    rerender(<IndicadorPrioridad prioridad="media" />);
    expect(screen.getByText('Media')).toBeInTheDocument();
    rerender(<IndicadorPrioridad prioridad="alta" />);
    expect(screen.getByText('Alta')).toBeInTheDocument();
  });

  it('TablaDatos muestra estado vacío cuando no hay filas', () => {
    render(
      <TablaDatos
        columnas={[{ clave: 'a', encabezado: 'A', renderizar: (x: string) => x }]}
        filas={[]}
        claveFila={(x) => x}
        estadoVacio={<div data-testid="vacio">No hay datos</div>}
      />,
    );
    expect(screen.getByTestId('vacio')).toBeInTheDocument();
  });

  it('accionesAdmin cumple spec sección 0', () => {
    expect(accionesAdmin('cerrado')).toEqual([]);
    expect(accionesAdmin('abierto').length).toBe(2);
  });
});

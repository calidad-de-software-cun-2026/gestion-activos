import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';
import { BadgeEstadoEquipo } from '../shared/ui/badge';

describe('EtiquetaEstado', () => {
  it('muestra texto correcto por estado', () => {
    const { rerender } = render(<BadgeEstadoEquipo estado="disponible" />);
    expect(screen.getByText('Disponible')).toBeInTheDocument();
    rerender(<BadgeEstadoEquipo estado="asignado" />);
    expect(screen.getByText('Asignado')).toBeInTheDocument();
    rerender(<BadgeEstadoEquipo estado="en_mantenimiento" />);
    expect(screen.getByText('En mantenimiento')).toBeInTheDocument();
    rerender(<BadgeEstadoEquipo estado="dado_de_baja" />);
    expect(screen.getByText('Dado de baja')).toBeInTheDocument();
  });
});

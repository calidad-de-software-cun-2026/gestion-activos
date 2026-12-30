import { fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { Ban, Eye, Pencil } from 'lucide-react';
import { describe, expect, it, vi } from 'vitest';
import { MenuAcciones, type AccionMenu } from '../shared/ui/menuAcciones';

function pintar(acciones: AccionMenu[]) {
  return render(
    <MemoryRouter>
      <MenuAcciones nombre="Ana" acciones={acciones} />
    </MemoryRouter>,
  );
}
const opcion = (name: string) => screen.getByRole('menuitem', { name, hidden: true });

describe('MenuAcciones', () => {
  it('el botón nombra el registro y controla su menú', () => {
    pintar([{ etiqueta: 'Editar', icono: Pencil, onElegir: vi.fn() }]);
    const boton = screen.getByRole('button', { name: 'Acciones de Ana' });
    const menu = screen.getByRole('menu', { hidden: true });
    expect(boton).toHaveAttribute('popovertarget', menu.id);
    expect(boton).toHaveAttribute('aria-expanded', 'false');
  });

  it('ejecuta solo la acción elegida y devuelve el foco al botón', () => {
    const editar = vi.fn();
    const desactivar = vi.fn();
    pintar([
      { etiqueta: 'Editar', icono: Pencil, onElegir: editar },
      { etiqueta: 'Desactivar', icono: Ban, peligro: true, onElegir: desactivar },
    ]);
    fireEvent.click(opcion('Desactivar'));
    expect(desactivar).toHaveBeenCalledOnce();
    expect(editar).not.toHaveBeenCalled();
    expect(screen.getByRole('button', { name: 'Acciones de Ana' })).toHaveFocus();
  });

  it('las acciones con destino son enlaces', () => {
    pintar([{ etiqueta: 'Ver detalle', icono: Eye, to: '/equipos/e1' }]);
    expect(opcion('Ver detalle')).toHaveAttribute('href', '/equipos/e1');
  });

  it('las flechas recorren las opciones y dan la vuelta', () => {
    pintar([
      { etiqueta: 'Editar', icono: Pencil, onElegir: vi.fn() },
      { etiqueta: 'Desactivar', icono: Ban, onElegir: vi.fn() },
    ]);
    opcion('Editar').focus();
    fireEvent.keyDown(opcion('Editar'), { key: 'ArrowDown' });
    expect(opcion('Desactivar')).toHaveFocus();
    fireEvent.keyDown(opcion('Desactivar'), { key: 'ArrowDown' });
    expect(opcion('Editar')).toHaveFocus();
  });

  it('sin acciones no pinta nada', () => {
    const { container } = pintar([]);
    expect(container).toBeEmptyDOMElement();
  });
});

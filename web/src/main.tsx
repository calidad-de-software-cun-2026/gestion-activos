// Punto de entrada de la aplicación web.
// Capa: bootstrap frontend; monta React y estilos globales.

import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import App from './App';
import './index.css';

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <App />
  </StrictMode>,
);

// Punto de entrada de la aplicación web.
// Capa: bootstrap frontend; monta React, la caché de consultas y estilos globales.

import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import App from './App';
import './index.css';

// Caché compartida por todos los módulos (useTickets, useEquipos, useUsuarios...).
// Realtime ya avisa de los cambios de tickets: no hace falta recargar al volver a la pestaña.
const clienteConsultas = new QueryClient({
  defaultOptions: {
    queries: { retry: 1, refetchOnWindowFocus: false, staleTime: 30_000 },
  },
});

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <QueryClientProvider client={clienteConsultas}>
      <App />
    </QueryClientProvider>
  </StrictMode>,
);

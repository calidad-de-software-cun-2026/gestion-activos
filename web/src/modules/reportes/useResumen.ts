// Hook de resumen/dashboard. Capa: módulo reportes (RF-11).
import { useQuery } from '@tanstack/react-query';
import { obtenerResumen } from './reportes.api';

export function useResumen(dias: number) {
  return useQuery({
    queryKey: ['reportes', dias],
    queryFn: () => obtenerResumen(dias),
  });
}

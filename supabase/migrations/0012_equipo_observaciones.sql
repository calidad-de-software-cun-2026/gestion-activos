-- 0012_equipo_observaciones_y_tipos.sql
-- Agrega campo de observaciones a equipos para detalles de estado físico.
-- También se actualiza el esquema para soportar mejor la descripción del equipo.

alter table public.equipos
  add column observaciones text;

comment on column public.equipos.observaciones is 'Detalles adicionales del equipo (ej: es de segunda, tiene daños físicos, etc.)';

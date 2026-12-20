-- 0020_capacidad_e_indices.sql
-- Capa: base de datos. Refuerzo de capacidad y rendimiento para listados.
--
-- 1) Límite atómico de 4 tickets activos por técnico (defensa en DB ante carreras).
-- 2) Índices para paginación por fecha de creación (admin tickets/equipos).

create or replace function public.validar_capacidad_tecnico()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_activos integer;
begin
  -- Solo aplica cuando el ticket queda activo y con técnico.
  if new.tecnico_id is null or new.estado not in ('asignado', 'en_proceso') then
    return new;
  end if;

  -- Sin cambio relevante: ya estaba activo para el mismo técnico.
  if tg_op = 'UPDATE'
    and new.tecnico_id is not distinct from old.tecnico_id
    and old.estado in ('asignado', 'en_proceso')
    and new.estado in ('asignado', 'en_proceso')
  then
    return new;
  end if;

  -- Serializa por técnico para evitar carreras entre asignaciones concurrentes.
  perform pg_advisory_xact_lock(hashtext('capacidad-ticket:' || new.tecnico_id::text));

  select count(*) into v_activos
  from public.tickets t
  where t.tecnico_id = new.tecnico_id
    and t.estado in ('asignado', 'en_proceso')
    and t.id <> new.id;

  if v_activos >= 4 then
    raise exception 'El técnico ya tiene 4 tickets activos (máximo permitido)'
      using errcode = 'P0001';
  end if;

  return new;
end;
$$;

revoke execute on function public.validar_capacidad_tecnico() from public, anon, authenticated;

drop trigger if exists trg_validar_capacidad_tecnico on public.tickets;
create trigger trg_validar_capacidad_tecnico
before insert or update on public.tickets
for each row execute function public.validar_capacidad_tecnico();

-- Paginación admin: ORDER BY creado_en DESC, id DESC
create index if not exists idx_tickets_creado_en_id
  on public.tickets (creado_en desc, id desc);

create index if not exists idx_equipos_creado_en_id
  on public.equipos (creado_en desc, id desc);

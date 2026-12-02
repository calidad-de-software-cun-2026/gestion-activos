-- 0004_equipos_reglas.sql
-- Capa: base de datos. Código automático de equipos (EQ-0001...) y reglas de asignación.
-- Las reglas viven aquí para que web, escritorio y backend no puedan saltárselas.

-- ---------- Código automático ----------

-- Regla RF-03: el código lo genera la BD en orden y nunca se repite.
create sequence public.equipos_codigo_seq;

-- Arranca después del mayor código existente (si ya hay equipos cargados).
select setval(
  'public.equipos_codigo_seq',
  greatest(coalesce((select max(substring(codigo from '^EQ-(\d+)$')::int) from public.equipos), 0), 1),
  exists (select 1 from public.equipos)
);

alter table public.equipos
  alter column codigo set default 'EQ-' || lpad(nextval('public.equipos_codigo_seq')::text, 4, '0');

grant usage, select on sequence public.equipos_codigo_seq to authenticated;

-- ---------- Reglas de equipos ----------

-- Valida cada alta o cambio de un equipo.
-- Regla RF-03: el código no cambia nunca (ya está impreso en el QR).
-- Regla RF-04: un equipo asignado tiene dueño, y ese dueño es un empleado activo.
create or replace function public.validar_equipo()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol    public.rol_usuario;
  v_activo boolean;
begin
  if tg_op = 'UPDATE' and new.codigo is distinct from old.codigo then
    raise exception 'El código del equipo no se puede cambiar: ya está impreso en el QR'
      using errcode = 'P0001';
  end if;

  -- Regla RF-04: estado y dueño deben ser coherentes.
  if new.asignado_a is null and new.estado = 'asignado' then
    raise exception 'Un equipo en estado "asignado" necesita un empleado'
      using errcode = 'P0001';
  end if;

  if new.asignado_a is not null then
    if new.estado not in ('asignado', 'en_mantenimiento') then
      raise exception 'Un equipo % no puede tener empleado asignado', new.estado
        using errcode = 'P0001';
    end if;

    select p.rol, p.activo into v_rol, v_activo
    from public.perfiles p
    where p.id = new.asignado_a;

    if v_rol is distinct from 'empleado' or not coalesce(v_activo, false) then
      raise exception 'Solo se puede asignar un equipo a un empleado activo'
        using errcode = 'P0001';
    end if;
  end if;

  return new;
end;
$$;

create trigger trg_validar_equipo
before insert or update on public.equipos
for each row
execute function public.validar_equipo();

revoke execute on function public.validar_equipo() from public, anon, authenticated;

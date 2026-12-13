-- 0015_proteger_perfiles.sql
-- Capa: base de datos. Refuerza las reglas de administración de perfiles.
--
-- El backend ya impide que un admin cambie su propio rol o se desactive, y que un
-- técnico con tickets activos (o un empleado con equipos) pierda su rol. Pero el
-- frontend también habla con Supabase directamente: sin estas reglas en la base,
-- un admin podía saltárselas y dejar el sistema sin administradores activos.
--
-- La función solo actúa cuando hay un usuario autenticado. El backend usa la llave
-- de servicio (auth.uid() null) y mantiene sus propias validaciones.

create or replace function public.validar_perfil()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admins_activos integer;
begin
  -- Sin usuario autenticado: backend o seed, que ya validaron sus reglas.
  if auth.uid() is null then
    return new;
  end if;

  -- Nadie cambia su propio rol ni se desactiva a sí mismo.
  if new.id = auth.uid() then
    if new.rol is distinct from old.rol then
      raise exception 'No puedes cambiar tu propio rol' using errcode = 'P0001';
    end if;
    if old.activo and not new.activo then
      raise exception 'No puedes desactivarte a ti mismo' using errcode = 'P0001';
    end if;
  end if;

  -- Siempre debe quedar al menos un administrador activo.
  if old.rol = 'admin' and old.activo
    and (new.rol <> 'admin' or not new.activo)
  then
    select count(*) into v_admins_activos
    from public.perfiles p
    where p.rol = 'admin' and p.activo and p.id <> new.id;

    if v_admins_activos = 0 then
      raise exception 'Debe existir al menos un administrador activo'
        using errcode = 'P0001';
    end if;
  end if;

  -- Regla RF-02: un técnico con tickets activos no cambia de rol ni se desactiva.
  if old.rol = 'tecnico' and old.activo
    and (new.rol <> 'tecnico' or not new.activo)
    and exists (
      select 1 from public.tickets t
      where t.tecnico_id = new.id
        and t.estado in ('asignado', 'en_proceso')
    )
  then
    raise exception 'El técnico tiene tickets asignados o en proceso; reasigna sus tickets primero'
      using errcode = 'P0001';
  end if;

  -- Regla RF-02: un empleado con equipos no cambia de rol ni se desactiva.
  if old.rol = 'empleado' and old.activo
    and (new.rol <> 'empleado' or not new.activo)
    and exists (
      select 1 from public.equipos e
      where e.asignado_a = new.id
    )
  then
    raise exception 'El empleado tiene equipos asignados; devuelve sus equipos primero'
      using errcode = 'P0001';
  end if;

  return new;
end;
$$;

revoke execute on function public.validar_perfil() from public, anon, authenticated;

drop trigger if exists trg_validar_perfil on public.perfiles;

create trigger trg_validar_perfil
before update on public.perfiles
for each row
execute function public.validar_perfil();

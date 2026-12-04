-- 0008_tickets_descripcion.sql
-- Capa: base de datos. Regla RF-05: la descripción de la falla tiene entre 10 y 1000
-- caracteres (sin contar espacios de los extremos). Los clientes ya lo validan, pero
-- quien llama directo a la API podía guardar "x".

alter table public.tickets
  add constraint tickets_descripcion_longitud
  check (char_length(btrim(descripcion)) between 10 and 1000);

-- Mensaje en español para la app (el check daría un error 23514 genérico).
create or replace function public.validar_ticket_nuevo()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_estado_equipo public.estado_equipo;
begin
  select e.estado into v_estado_equipo from public.equipos e where e.id = new.equipo_id;

  if v_estado_equipo = 'dado_de_baja' then
    raise exception 'No se pueden reportar fallas de un equipo dado de baja'
      using errcode = 'P0001';
  end if;

  if char_length(btrim(coalesce(new.descripcion, ''))) < 10 then
    raise exception 'Describe la falla con al menos 10 caracteres' using errcode = 'P0001';
  end if;

  return new;
end;
$$;

revoke execute on function public.validar_ticket_nuevo() from public, anon, authenticated;

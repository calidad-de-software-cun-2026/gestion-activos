-- 0021_seguridad_vencidos_y_contrasena.sql
-- Capa: base de datos. Hardening de seguridad.
--
-- 1) devolver_tickets_vencidos() queda solo para service_role (backend).
--    La ejecución lazy ya no se dispara desde el cliente web general.
-- 2) marcar_contrasena_cambiada() limpia la marca de primer ingreso para un usuario.
--    La ejecuta solo el backend (service_role) después de cambiar la contraseña.

revoke execute on function public.devolver_tickets_vencidos(integer) from public, anon, authenticated;
grant execute on function public.devolver_tickets_vencidos(integer) to service_role;

create or replace function public.marcar_contrasena_cambiada(p_usuario_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_usuario_id is null then
    raise exception 'Usuario inválido' using errcode = 'P0001';
  end if;

  update public.perfiles
  set debe_cambiar_contrasena = false
  where id = p_usuario_id
    and debe_cambiar_contrasena = true;

  return found;
end;
$$;

revoke execute on function public.marcar_contrasena_cambiada(uuid) from public, anon, authenticated;
grant execute on function public.marcar_contrasena_cambiada(uuid) to service_role;

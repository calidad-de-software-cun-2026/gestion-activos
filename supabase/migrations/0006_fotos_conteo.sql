-- 0006_fotos_conteo.sql
-- Capa: base de datos. Corrige la política de fotos de 0005: contaba las fotos con una
-- subconsulta sobre la misma tabla ticket_fotos, y Postgres la rechaza por recursión
-- infinita de RLS ("infinite recursion detected in policy"). El conteo pasa a una
-- función security definer, que no vuelve a evaluar las políticas de la tabla.

create or replace function public.fotos_de_ticket(p_ticket_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::integer from public.ticket_fotos f where f.ticket_id = p_ticket_id;
$$;

revoke execute on function public.fotos_de_ticket(uuid) from public, anon;
grant execute on function public.fotos_de_ticket(uuid) to authenticated;

-- Regla RF-07: el técnico sube fotos solo mientras atiende (asignado o en proceso), hasta 5.
drop policy ticket_fotos_insert_tecnico_asignado on public.ticket_fotos;
create policy ticket_fotos_insert_tecnico_asignado
on public.ticket_fotos
for insert
to authenticated
with check (
  exists (
    select 1
    from public.tickets t
    where t.id = ticket_id
      and t.tecnico_id = auth.uid()
      and t.estado in ('asignado', 'en_proceso')
      and public.mi_rol() = 'tecnico'
  )
  and ruta like 'tickets/' || ticket_id::text || '/%'
  and public.fotos_de_ticket(ticket_id) < 5
);

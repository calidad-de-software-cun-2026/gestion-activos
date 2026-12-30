-- 0016_refuerzo_alta_tickets.sql
-- Capa: base de datos. Defensa en profundidad para el alta de tickets del empleado.
--
-- El trigger validar_ticket_nuevo() (0013) ya rechaza los tickets sobre equipos ajenos,
-- pero esa regla vivía solo en el trigger. Esta migración repite la condición en la
-- política RLS: aunque el trigger falte o se reemplace, la base no acepta un ticket
-- de un empleado sobre un equipo que no tiene asignado.

drop policy if exists tickets_insert_empleado on public.tickets;

create policy tickets_insert_empleado
on public.tickets
for insert
to authenticated
with check (
  public.mi_rol() = 'empleado'
  and creado_por = auth.uid()
  and estado = 'abierto'
  and tecnico_id is null
  and exists (
    select 1
    from public.equipos e
    where e.id = equipo_id
      and e.asignado_a = auth.uid()
  )
);

-- 0002_rls.sql
-- Activa Row Level Security y define políticas por tabla y operación.
-- Regla RNF-SEG-01: acceso a datos restringido por RLS según rol y propiedad.

-- Activar RLS en todas las tablas
alter table public.perfiles enable row level security;
alter table public.equipos enable row level security;
alter table public.tickets enable row level security;
alter table public.ticket_eventos enable row level security;
alter table public.ticket_fotos enable row level security;
alter table public.mantenimientos enable row level security;

-- =====================
-- PERFILES
-- =====================

-- Perfiles: cualquier usuario activo puede ver perfiles para consultar nombres.
create policy perfiles_select_usuarios_activos
on public.perfiles
for select
to authenticated
using (public.mi_rol() is not null);

-- Perfiles: solo admin puede crear perfiles.
create policy perfiles_insert_admin
on public.perfiles
for insert
to authenticated
with check (public.mi_rol() = 'admin');

-- Perfiles: solo admin puede actualizar perfiles.
create policy perfiles_update_admin
on public.perfiles
for update
to authenticated
using (public.mi_rol() = 'admin')
with check (public.mi_rol() = 'admin');

-- Perfiles: solo admin puede eliminar perfiles.
create policy perfiles_delete_admin
on public.perfiles
for delete
to authenticated
using (public.mi_rol() = 'admin');

-- =====================
-- EQUIPOS
-- =====================

-- Equipos: admin y técnicos pueden ver todos los equipos.
-- Los empleados solo pueden ver los equipos que tienen asignados.
create policy equipos_select_restringido
on public.equipos
for select
to authenticated
using (
  public.mi_rol() in ('admin', 'tecnico')
  or (public.mi_rol() = 'empleado' and asignado_a = auth.uid())
);

-- Equipos: solo admin puede crear equipos.
create policy equipos_insert_admin
on public.equipos
for insert
to authenticated
with check (public.mi_rol() = 'admin');

-- Equipos: solo admin puede actualizar equipos.
create policy equipos_update_admin
on public.equipos
for update
to authenticated
using (public.mi_rol() = 'admin')
with check (public.mi_rol() = 'admin');

-- Equipos: solo admin puede eliminar equipos.
create policy equipos_delete_admin
on public.equipos
for delete
to authenticated
using (public.mi_rol() = 'admin');

-- =====================
-- TICKETS
-- =====================

-- Tickets: el creador, el técnico asignado o un admin pueden ver el ticket.
-- mi_rol() is not null: un usuario desactivado deja de ver incluso sus propios tickets.
create policy tickets_select_propietario_tecnico_o_admin
on public.tickets
for select
to authenticated
using (
  public.mi_rol() is not null
  and (
    creado_por = auth.uid()
    or tecnico_id = auth.uid()
    or public.mi_rol() = 'admin'
  )
);

-- Tickets: un empleado puede crear tickets propios, en estado abierto y sin técnico asignado.
create policy tickets_insert_empleado
on public.tickets
for insert
to authenticated
with check (
  public.mi_rol() = 'empleado'
  and creado_por = auth.uid()
  and estado = 'abierto'
  and tecnico_id is null
);

-- Tickets: el técnico asignado puede actualizar su ticket (validaciones de negocio en trigger).
-- Regla RF-07: el técnico no retrocede ni cierra tickets.
create policy tickets_update_tecnico_asignado
on public.tickets
for update
to authenticated
using (
  public.mi_rol() = 'tecnico'
  and tecnico_id = auth.uid()
)
with check (
  public.mi_rol() = 'tecnico'
  and tecnico_id = auth.uid()
);

-- Tickets: el admin puede actualizar cualquier ticket.
-- Regla RF-08: solo el admin puede cerrar tickets.
create policy tickets_update_admin
on public.tickets
for update
to authenticated
using (public.mi_rol() = 'admin')
with check (public.mi_rol() = 'admin');

-- Tickets: solo admin puede eliminar tickets.
create policy tickets_delete_admin
on public.tickets
for delete
to authenticated
using (public.mi_rol() = 'admin');

-- =====================
-- TICKET_EVENTOS
-- =====================

-- Ticket eventos: visibles si el usuario puede ver el ticket asociado.
create policy ticket_eventos_select_visibles_por_ticket
on public.ticket_eventos
for select
to authenticated
using (
  exists (
    select 1
    from public.tickets t
    where t.id = ticket_id
  )
);

-- Ticket eventos: nadie inserta directamente; solo el trigger security definer.
-- No se crea política de insert para authenticated.

-- Ticket eventos: nadie actualiza eventos.
-- No se crea política de update para authenticated.

-- Ticket eventos: nadie elimina eventos.
-- No se crea política de delete para authenticated.

-- =====================
-- TICKET_FOTOS
-- =====================

-- Ticket fotos: visibles si el usuario puede ver el ticket asociado.
create policy ticket_fotos_select_visibles_por_ticket
on public.ticket_fotos
for select
to authenticated
using (
  exists (
    select 1
    from public.tickets t
    where t.id = ticket_id
  )
);

-- Ticket fotos: el técnico asignado al ticket puede insertar fotos en la ruta del ticket.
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
      and public.mi_rol() = 'tecnico'
  )
  and ruta like 'tickets/' || ticket_id::text || '/%'
);

-- Ticket fotos: nadie actualiza fotos.
-- No se crea política de update para authenticated.

-- Ticket fotos: solo admin puede eliminar fotos.
create policy ticket_fotos_delete_admin
on public.ticket_fotos
for delete
to authenticated
using (public.mi_rol() = 'admin');

-- =====================
-- MANTENIMIENTOS
-- =====================

-- Mantenimientos: admin y técnicos pueden ver todos los mantenimientos.
-- Los empleados solo pueden ver mantenimientos de sus propios equipos.
create policy mantenimientos_select_restringido
on public.mantenimientos
for select
to authenticated
using (
  public.mi_rol() in ('admin', 'tecnico')
  or (
    public.mi_rol() = 'empleado'
    and exists (
      select 1
      from public.equipos e
      where e.id = equipo_id
        and e.asignado_a = auth.uid()
    )
  )
);

-- Mantenimientos: admin puede crear mantenimientos.
create policy mantenimientos_insert_admin
on public.mantenimientos
for insert
to authenticated
with check (public.mi_rol() = 'admin');

-- Mantenimientos: técnico puede crear mantenimientos donde él es el técnico.
create policy mantenimientos_insert_tecnico
on public.mantenimientos
for insert
to authenticated
with check (
  public.mi_rol() = 'tecnico'
  and tecnico_id = auth.uid()
);

-- Mantenimientos: solo admin puede actualizar mantenimientos.
create policy mantenimientos_update_admin
on public.mantenimientos
for update
to authenticated
using (public.mi_rol() = 'admin')
with check (public.mi_rol() = 'admin');

-- Mantenimientos: solo admin puede eliminar mantenimientos.
create policy mantenimientos_delete_admin
on public.mantenimientos
for delete
to authenticated
using (public.mi_rol() = 'admin');

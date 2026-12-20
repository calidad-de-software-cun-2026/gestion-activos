-- 0010_refuerzo_rls.sql
-- Aplica los cambios de aislamiento de datos que se actualizaron en la migración 0002.
-- Se crea como una nueva migración para que pueda subirse a una base de datos ya existente
-- sin causar conflictos con el historial de migraciones.

-- REFUERZO DE EQUIPOS:
-- Eliminar la política anterior (si existe) y aplicar la nueva restrictiva para empleados.
drop policy if exists equipos_select_usuarios_activos on public.equipos;
drop policy if exists equipos_select_restringido on public.equipos;

create policy equipos_select_restringido
on public.equipos
for select
to authenticated
using (
  public.mi_rol() in ('admin', 'tecnico')
  or (public.mi_rol() = 'empleado' and asignado_a = auth.uid())
);

-- REFUERZO DE MANTENIMIENTOS:
-- Eliminar la política anterior (si existe) y aplicar la nueva restrictiva para empleados.
drop policy if exists mantenimientos_select_usuarios_activos on public.mantenimientos;
drop policy if exists mantenimientos_select_restringido on public.mantenimientos;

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

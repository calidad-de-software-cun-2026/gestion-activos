-- 0009_mantenimientos_historial_reportes.sql
-- Capa: base de datos. Fase 4: reglas de mantenimientos (RF-09), historial de un equipo
-- (RF-10) y resumen para el dashboard (RF-11).

-- ---------- Mantenimientos: quién lo registró y reglas (RF-09) ----------

-- Quién lo escribió en el sistema (el admin puede registrar uno hecho por un técnico).
alter table public.mantenimientos
  add column registrado_por uuid references public.perfiles(id);
create index idx_mantenimientos_registrado_por on public.mantenimientos(registrado_por);

alter table public.mantenimientos
  add constraint mantenimientos_observaciones_largo
  check (observaciones is null or char_length(observaciones) <= 1000);

-- Regla RF-09: el responsable es un técnico activo, la fecha no es futura y no se
-- registran mantenimientos de equipos dados de baja. Los mensajes van al usuario (P0001).
create or replace function public.validar_mantenimiento()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    -- Lo pone la base de datos, nunca el cliente.
    new.registrado_por := auth.uid();
    new.creado_en := now();
    if exists (select 1 from public.equipos e
               where e.id = new.equipo_id and e.estado = 'dado_de_baja') then
      raise exception 'No se registran mantenimientos de equipos dados de baja'
        using errcode = 'P0001';
    end if;
  else
    -- Al editar no cambia de equipo ni pierde quién y cuándo se registró.
    new.equipo_id := old.equipo_id;
    new.registrado_por := old.registrado_por;
    new.creado_en := old.creado_en;
  end if;

  if not exists (select 1 from public.perfiles p
                 where p.id = new.tecnico_id and p.rol = 'tecnico' and p.activo) then
    raise exception 'El responsable debe ser un técnico activo' using errcode = 'P0001';
  end if;

  if new.fecha > current_date then
    raise exception 'La fecha del mantenimiento no puede ser futura' using errcode = 'P0001';
  end if;

  new.observaciones := nullif(btrim(new.observaciones), '');
  return new;
end;
$$;

revoke execute on function public.validar_mantenimiento() from public, anon, authenticated;

create trigger trg_validar_mantenimiento
before insert or update on public.mantenimientos
for each row execute function public.validar_mantenimiento();

-- ---------- Historial de un equipo (RF-10) ----------

-- Une mantenimientos y tickets de un equipo, del más reciente al más antiguo.
-- security definer para que el técnico vea las soluciones anteriores del equipo aunque
-- esos tickets no sean suyos. Por eso los permisos se revisan aquí:
--   admin y técnico: todo el historial del equipo.
--   empleado: solo equipos asignados a él, y de los tickets solo los que él creó.
create or replace function public.historial_equipo(p_equipo_id uuid)
returns table (
  fecha       timestamptz,
  origen      text,   -- 'mantenimiento' | 'ticket'
  tipo        text,   -- preventivo/correctivo, o el estado del ticket
  titulo      text,
  detalle     text,
  responsable text,
  referencia  uuid    -- id del mantenimiento o del ticket
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_rol public.rol_usuario := public.mi_rol();
begin
  if v_rol is null then
    raise exception 'No autorizado' using errcode = '42501';
  end if;
  if v_rol = 'empleado' and not exists (
    select 1 from public.equipos e where e.id = p_equipo_id and e.asignado_a = auth.uid()
  ) then
    raise exception 'No tienes acceso a este equipo' using errcode = '42501';
  end if;

  return query
  select * from (
    select m.fecha::timestamptz,
           'mantenimiento'::text,
           m.tipo::text,
           'Mantenimiento ' || m.tipo::text,
           m.observaciones,
           p.nombre,
           m.id
    from public.mantenimientos m
    join public.perfiles p on p.id = m.tecnico_id
    where m.equipo_id = p_equipo_id
    union all
    select t.creado_en,
           'ticket'::text,
           t.estado::text,
           left(t.descripcion, 120),
           coalesce(t.solucion, t.diagnostico),
           pt.nombre,
           t.id
    from public.tickets t
    left join public.perfiles pt on pt.id = t.tecnico_id
    where t.equipo_id = p_equipo_id
      and (v_rol <> 'empleado' or t.creado_por = auth.uid())
  ) h
  order by 1 desc;
end;
$$;

revoke execute on function public.historial_equipo(uuid) from public, anon;
grant execute on function public.historial_equipo(uuid) to authenticated;

-- ---------- Resumen para el dashboard (RF-11) ----------

-- Métricas de tickets y equipos. Solo la llama el backend (GET /reportes/resumen) con la
-- llave secreta, después de comprobar que es un admin: authenticated no tiene permiso.
-- p_dias: tamaño del periodo para las métricas "recientes" (por defecto 30 días).
create or replace function public.reporte_resumen(p_dias integer default 30)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with periodo as (
    select now() - make_interval(days => greatest(1, least(p_dias, 365))) as desde
  )
  select jsonb_build_object(
    'dias', greatest(1, least(p_dias, 365)),
    -- Todos los estados aparecen, aunque tengan 0.
    'tickets_por_estado', (
      select jsonb_object_agg(e::text, (select count(*) from public.tickets t where t.estado = e))
      from unnest(enum_range(null::public.estado_ticket)) e),
    'equipos_por_estado', (
      select jsonb_object_agg(e::text, (select count(*) from public.equipos q where q.estado = e))
      from unnest(enum_range(null::public.estado_equipo)) e),
    -- Pendientes = sin resolver (abierto, asignado, en_proceso).
    'pendientes_por_prioridad', (
      select jsonb_object_agg(pr::text, (
        select count(*) from public.tickets t
        where t.prioridad = pr and t.estado in ('abierto', 'asignado', 'en_proceso')))
      from unnest(enum_range(null::public.prioridad_ticket)) pr),
    'creados_en_periodo', (
      select count(*) from public.tickets t, periodo where t.creado_en >= periodo.desde),
    'cerrados_en_periodo', (
      select count(*) from public.tickets t, periodo where t.cerrado_en >= periodo.desde),
    -- Horas promedio entre crear y cerrar, de los cerrados en el periodo (null si no hay).
    'horas_promedio_cierre', (
      select round((extract(epoch from avg(t.cerrado_en - t.creado_en)) / 3600)::numeric, 1)
      from public.tickets t, periodo where t.cerrado_en >= periodo.desde),
    'mantenimientos_en_periodo', (
      select jsonb_object_agg(tp::text, (
        select count(*) from public.mantenimientos m, periodo
        where m.tipo = tp and m.fecha >= periodo.desde::date))
      from unnest(enum_range(null::public.tipo_mantenimiento)) tp),
    -- Los 5 equipos con más tickets creados en el periodo.
    'equipos_con_mas_tickets', coalesce((
      select jsonb_agg(x order by x.total desc, x.codigo)
      from (
        select q.id, q.codigo, q.tipo, q.marca, q.modelo, count(*) as total
        from public.tickets t
        join public.equipos q on q.id = t.equipo_id, periodo
        where t.creado_en >= periodo.desde
        group by q.id
        order by total desc, q.codigo
        limit 5
      ) x), '[]'::jsonb)
  );
$$;

revoke execute on function public.reporte_resumen(integer) from public, anon, authenticated;
grant execute on function public.reporte_resumen(integer) to service_role;

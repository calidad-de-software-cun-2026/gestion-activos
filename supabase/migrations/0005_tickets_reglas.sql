-- 0005_tickets_reglas.sql
-- Capa: base de datos. Reglas del flujo de tickets para TODOS (admin, backend y técnico),
-- límites de fotos y Realtime. Completa lo de 0001 (que solo limitaba al técnico).
--
-- Flujo:  abierto -> asignado -> en_proceso -> resuelto -> cerrado
--   admin/backend: abierto -> asignado (con técnico)      asignar
--                  asignado|en_proceso -> asignado        reasignar (cambia el técnico)
--                  resuelto -> en_proceso                 devolver al técnico
--                  resuelto|abierto -> cerrado            cerrar (abierto = descartar)
--   técnico:       asignado -> en_proceso -> resuelto     (ya validado en 0001)
--   cerrado es final: nadie lo modifica.

-- ---------- Alta de tickets ----------

-- Regla RF-05: no se reportan fallas de equipos dados de baja.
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

  if btrim(coalesce(new.descripcion, '')) = '' then
    raise exception 'Describe la falla del equipo' using errcode = 'P0001';
  end if;

  return new;
end;
$$;

create trigger trg_validar_ticket_nuevo
before insert on public.tickets
for each row
execute function public.validar_ticket_nuevo();

-- ---------- Cambios de tickets (reemplaza la función de 0001) ----------

create or replace function public.validar_cambio_ticket()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol            public.rol_usuario;
  v_tecnico_rol    public.rol_usuario;
  v_tecnico_activo boolean;
  v_cambia_estado  boolean := new.estado is distinct from old.estado;
  v_cambia_tecnico boolean := new.tecnico_id is distinct from old.tecnico_id;
begin
  -- Regla RF-08: un ticket cerrado es definitivo, para todos.
  if old.estado = 'cerrado' then
    raise exception 'El ticket está cerrado y no se puede modificar' using errcode = 'P0001';
  end if;

  if auth.uid() is not null then
    v_rol := public.mi_rol();

    if v_rol = 'tecnico' then
      -- Regla RF-07: el técnico solo toca estado, diagnóstico, solución y fecha de atención.
      if new.equipo_id   is distinct from old.equipo_id
        or new.creado_por  is distinct from old.creado_por
        or v_cambia_tecnico
        or new.descripcion is distinct from old.descripcion
        or new.prioridad   is distinct from old.prioridad
        or new.creado_en   is distinct from old.creado_en
      then
        raise exception 'El técnico no puede modificar campos protegidos del ticket'
          using errcode = 'P0001';
      end if;

      -- Regla RF-07: el técnico no retrocede ni cierra tickets.
      if v_cambia_estado
        and not (
          (old.estado = 'asignado'   and new.estado = 'en_proceso')
          or (old.estado = 'en_proceso' and new.estado = 'resuelto')
        )
      then
        raise exception 'Transición de estado no permitida para técnico: % -> %', old.estado, new.estado
          using errcode = 'P0001';
      end if;

      -- Mientras no esté en proceso, el técnico no escribe la atención.
      if old.estado = 'resuelto'
        and (new.diagnostico is distinct from old.diagnostico
          or new.solucion is distinct from old.solucion
          or new.fecha_atencion is distinct from old.fecha_atencion)
      then
        raise exception 'El ticket ya está resuelto; espera la revisión del administrador'
          using errcode = 'P0001';
      end if;

    elsif v_rol is distinct from 'admin' then
      raise exception 'Rol no autorizado para actualizar tickets' using errcode = 'P0001';
    end if;

    new.actualizado_por := auth.uid();
  end if;

  -- Desde aquí, reglas para admin y backend (el técnico ya quedó limitado arriba).
  if v_rol is distinct from 'tecnico' then
    -- Los datos del reporte son del empleado.
    if new.equipo_id is distinct from old.equipo_id
      or new.creado_por is distinct from old.creado_por
      or new.creado_en is distinct from old.creado_en
    then
      raise exception 'El equipo, el autor y la fecha del reporte no se pueden cambiar'
        using errcode = 'P0001';
    end if;

    -- Regla RF-06: asignar o reasignar deja el ticket en "asignado".
    if v_cambia_tecnico then
      if new.tecnico_id is null then
        raise exception 'No se puede quitar el técnico de un ticket' using errcode = 'P0001';
      end if;
      if old.estado not in ('abierto', 'asignado', 'en_proceso') or new.estado <> 'asignado' then
        raise exception 'Solo se asignan tickets abiertos, asignados o en proceso, y quedan en "asignado"'
          using errcode = 'P0001';
      end if;
    elsif v_cambia_estado
      and not (
        (old.estado = 'resuelto' and new.estado in ('en_proceso', 'cerrado'))
        or (old.estado = 'abierto' and new.estado = 'cerrado')
      )
    then
      raise exception 'Transición de estado no permitida: % -> %', old.estado, new.estado
        using errcode = 'P0001';
    end if;
  end if;

  -- Regla RF-06: el técnico asignado es un técnico activo.
  if v_cambia_tecnico then
    select p.rol, p.activo into v_tecnico_rol, v_tecnico_activo
    from public.perfiles p where p.id = new.tecnico_id;
    if v_tecnico_rol is distinct from 'tecnico' or not coalesce(v_tecnico_activo, false) then
      raise exception 'Solo se puede asignar un técnico activo' using errcode = 'P0001';
    end if;
  end if;

  -- Regla RF-07: para resolver hay que explicar qué pasó y cómo se arregló.
  if v_cambia_estado and new.estado = 'resuelto'
    and (btrim(coalesce(new.diagnostico, '')) = '' or btrim(coalesce(new.solucion, '')) = '')
  then
    raise exception 'Para marcar como resuelto escribe el diagnóstico y la solución'
      using errcode = 'P0001';
  end if;

  -- Regla RF-08: cerrado_en lo calcula la BD, nunca el cliente.
  if new.estado = 'cerrado' then
    new.cerrado_en := now();
  else
    new.cerrado_en := null;
  end if;

  new.actualizado_en := now();
  return new;
end;
$$;

-- El evento de reasignación también queda en el seguimiento (antes solo se registraba
-- el cambio de estado, y reasignar asignado -> asignado no lo es).
create or replace function public.registrar_evento_ticket()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.ticket_eventos (ticket_id, autor_id, estado_anterior, estado_nuevo, nota)
    values (new.id, coalesce(auth.uid(), new.actualizado_por, new.creado_por), null, new.estado, 'Ticket creado');
  elsif new.tecnico_id is distinct from old.tecnico_id then
    insert into public.ticket_eventos (ticket_id, autor_id, estado_anterior, estado_nuevo, nota)
    values (new.id, coalesce(auth.uid(), new.actualizado_por), old.estado, new.estado,
            case when old.tecnico_id is null then 'Técnico asignado' else 'Técnico reasignado' end);
  elsif new.estado is distinct from old.estado then
    insert into public.ticket_eventos (ticket_id, autor_id, estado_anterior, estado_nuevo, nota)
    values (new.id, coalesce(auth.uid(), new.actualizado_por), old.estado, new.estado,
            case
              when old.estado = 'resuelto' and new.estado = 'en_proceso' then 'Devuelto al técnico'
              when old.estado = 'abierto' and new.estado = 'cerrado' then 'Cerrado sin atender'
              else 'Cambio de estado'
            end);
  end if;
  return new;
end;
$$;

drop trigger trg_registrar_evento_ticket on public.tickets;
create trigger trg_registrar_evento_ticket
after insert or update of estado, tecnico_id on public.tickets
for each row
execute function public.registrar_evento_ticket();

revoke execute on function public.validar_ticket_nuevo() from public, anon, authenticated;
revoke execute on function public.validar_cambio_ticket() from public, anon, authenticated;
revoke execute on function public.registrar_evento_ticket() from public, anon, authenticated;

-- ---------- Fotos ----------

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
  and (select count(*) from public.ticket_fotos f where f.ticket_id = ticket_fotos.ticket_id) < 5
);

drop policy storage_fotos_insert_tecnico_asignado on storage.objects;
create policy storage_fotos_insert_tecnico_asignado
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'fotos-tickets'
  and (storage.foldername(name))[1] = 'tickets'
  and exists (
    select 1
    from public.tickets t
    where t.id::text = (storage.foldername(name))[2]
      and t.tecnico_id = auth.uid()
      and t.estado in ('asignado', 'en_proceso')
      and public.mi_rol() = 'tecnico'
  )
);

-- ---------- Realtime ----------
-- La lista de tickets se actualiza sola en web y app. Realtime respeta RLS:
-- cada quien solo recibe los cambios de los tickets que puede ver.
alter publication supabase_realtime add table public.tickets;

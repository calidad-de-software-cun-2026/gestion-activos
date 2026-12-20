-- 0019_cola_admin_y_limite_asignacion.sql
-- Capa: base de datos. Soporte para límite de carga y devolución automática a cola.
--
-- Cambios:
-- 1) Agrega tickets.iniciado_en: marca cuándo el técnico empezó (pasó a en_proceso).
-- 2) Permite la transición en_proceso -> abierto limpiando técnico (devolución a cola).
-- 3) Expone función devolver_tickets_vencidos() para ejecución lazy (backend/web).

alter table public.tickets
  add column if not exists iniciado_en timestamptz;

comment on column public.tickets.iniciado_en is
  'Momento en que el técnico pasó el ticket a en_proceso. Se limpia al salir de en_proceso.';

-- Los tickets que ya están en proceso no deben vencer de inmediato al migrar.
update public.tickets
set iniciado_en = coalesce(actualizado_en, now())
where estado = 'en_proceso' and iniciado_en is null;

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
      -- Regla RF-07: el técnico solo toca estado, diagnóstico, solución, atención y seguimiento.
      -- fecha_seguimiento NO es protegida: el técnico puede programarla.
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

      -- Un ticket resuelto ya no se edita por el técnico.
      if old.estado = 'resuelto'
        and (new.diagnostico is distinct from old.diagnostico
          or new.solucion is distinct from old.solucion
          or new.fecha_atencion is distinct from old.fecha_atencion)
      then
        raise exception 'El ticket ya está resuelto; espera la revisión del administrador'
          using errcode = 'P0001';
      end if;

      -- Seguimiento opcional (0014): solo se permite mientras el ticket está
      -- En Proceso. Con seguimiento pendiente el técnico no puede resolverlo:
      -- el ticket queda En Proceso hasta que limpie la fecha.
      if new.estado <> 'en_proceso' and new.fecha_seguimiento is not null then
        raise exception 'Solo se programa seguimiento con el ticket En Proceso'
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
        -- Única excepción: devolución automática a cola por vencimiento.
        if not (old.estado = 'en_proceso' and new.estado = 'abierto' and v_cambia_estado) then
          raise exception 'No se puede quitar el técnico de un ticket' using errcode = 'P0001';
        end if;
      elsif old.estado not in ('abierto', 'asignado', 'en_proceso') or new.estado <> 'asignado' then
        raise exception 'Solo se asignan tickets abiertos, asignados o en proceso, y quedan en "asignado"'
          using errcode = 'P0001';
      end if;
    elsif v_cambia_estado
      and not (
        -- Devolver al técnico o cerrar un ticket resuelto.
        (old.estado = 'resuelto' and new.estado in ('en_proceso', 'cerrado'))
        -- Cerrar/descartar un ticket abierto, asignado o en proceso (0017).
        or (old.estado in ('abierto', 'asignado', 'en_proceso') and new.estado = 'cerrado')
        -- Devolución automática a cola por vencimiento (0019).
        or (old.estado = 'en_proceso' and new.estado = 'abierto' and new.tecnico_id is null)
      )
    then
      raise exception 'Transición de estado no permitida: % -> %', old.estado, new.estado
        using errcode = 'P0001';
    end if;
  end if;

  -- Regla RF-06: el técnico asignado es un técnico activo.
  if v_cambia_tecnico and new.tecnico_id is not null then
    select p.rol, p.activo into v_tecnico_rol, v_tecnico_activo
    from public.perfiles p where p.id = new.tecnico_id;
    if v_tecnico_rol is distinct from 'tecnico' or not coalesce(v_tecnico_activo, false) then
      raise exception 'Solo se puede asignar un técnico activo'
        using errcode = 'P0001';
    end if;
  end if;

  -- Regla RF-07: para resolver hay que explicar qué pasó y cómo se arregló.
  if v_cambia_estado and new.estado = 'resuelto'
    and (btrim(coalesce(new.diagnostico, '')) = '' or btrim(coalesce(new.solucion, '')) = '')
  then
    raise exception 'Para marcar como resuelto escribe el diagnóstico y la solución'
      using errcode = 'P0001';
  end if;

  -- Marca de inicio real de atención.
  if new.estado = 'en_proceso' and old.estado is distinct from 'en_proceso' then
    new.iniciado_en := coalesce(new.iniciado_en, now());
  end if;

  -- Al salir de En Proceso el seguimiento deja de existir (0014). Así el admin
  -- puede cerrar y no queda una fecha pendiente colgada en un ticket resuelto.
  -- También limpiamos la marca de inicio para no dejar estado inconsistente.
  if old.estado = 'en_proceso' and new.estado <> 'en_proceso' then
    new.fecha_seguimiento := null;
    new.iniciado_en := null;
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

-- Devuelve a la cola (abierto, sin técnico) los tickets en proceso vencidos.
-- La ejecuta el backend de forma lazy; SECURITY DEFINER para poder actualizar.
create or replace function public.devolver_tickets_vencidos(p_horas integer default 4)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_cantidad integer;
  v_rol public.rol_usuario;
begin
  if p_horas < 1 then
    raise exception 'El plazo debe ser mayor a 0' using errcode = 'P0001';
  end if;

  if auth.uid() is not null then
    v_rol := public.mi_rol();
    if v_rol is distinct from 'admin' then
      raise exception 'No autorizado' using errcode = 'P0001';
    end if;
  end if;

  with vencidos as (
    update public.tickets
    set estado = 'abierto',
        tecnico_id = null,
        actualizado_por = null
    where estado = 'en_proceso'
      and iniciado_en is not null
      and iniciado_en < now() - make_interval(hours => p_horas)
    returning id
  )
  select count(*) into v_cantidad from vencidos;

  return coalesce(v_cantidad, 0);
end;
$$;

revoke execute on function public.devolver_tickets_vencidos(integer) from public, anon, authenticated;
grant execute on function public.devolver_tickets_vencidos(integer) to service_role;
grant execute on function public.devolver_tickets_vencidos(integer) to authenticated;

-- El evento registra que volvió solo a la cola por vencimiento.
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
            case
              when old.tecnico_id is null and new.tecnico_id is not null then 'Técnico asignado'
              when old.tecnico_id is not null and new.tecnico_id is null then 'Devuelto a la cola por vencimiento'
              else 'Técnico reasignado'
            end);
  elsif new.estado is distinct from old.estado then
    insert into public.ticket_eventos (ticket_id, autor_id, estado_anterior, estado_nuevo, nota)
    values (new.id, coalesce(auth.uid(), new.actualizado_por), old.estado, new.estado,
            case
              when old.estado = 'resuelto' and new.estado = 'en_proceso' then 'Devuelto al técnico'
              when old.estado = 'abierto' and new.estado = 'cerrado' then 'Cerrado sin atender'
              when old.estado = 'en_proceso' and new.estado = 'abierto' then 'Devuelto a la cola por vencimiento'
              else 'Cambio de estado'
            end);
  end if;
  return new;
end;
$$;

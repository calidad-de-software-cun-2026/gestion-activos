-- 0013_corregir_reglas_tickets.sql
-- Capa: base de datos. Corrige la regresión de 0011: al redefinir validar_cambio_ticket()
-- se perdieron las reglas de negocio de 0005 (ticket cerrado inmutable, restricciones de
-- admin/backend, técnico activo, diagnóstico+solución para resolver). Se restaura el cuerpo
-- completo de 0005 y se le suma el seguimiento por fecha de 0011.
--
-- Además: el empleado solo reporta fallas de equipos asignados a él, y el conteo de fotos
-- deja de ser un RPC enumerable (solo cuenta si el que llama tiene acceso al ticket).

-- ---------- Cambios de tickets: 0005 completo + fecha_seguimiento (0011) ----------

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

      -- Mientras no esté en proceso, el técnico no escribe la atención.
      if old.estado = 'resuelto'
        and (new.diagnostico is distinct from old.diagnostico
          or new.solucion is distinct from old.solucion
          or new.fecha_atencion is distinct from old.fecha_atencion)
      then
        raise exception 'El ticket ya está resuelto; espera la revisión del administrador'
          using errcode = 'P0001';
      end if;

      -- Seguimiento (0011): fuera de "en_proceso" el técnico debe programar la fecha.
      if new.fecha_seguimiento is null and new.estado <> 'en_proceso' then
        raise exception 'La fecha de seguimiento es obligatoria para el técnico'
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

-- ---------- Alta de tickets: solo equipos del empleado (suma a 0008) ----------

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

  -- Regla RF-05: el empleado solo reporta fallas de sus propios equipos.
  if public.mi_rol() = 'empleado' then
    if not exists (
      select 1 from public.equipos e
      where e.id = new.equipo_id and e.asignado_a = auth.uid()
    ) then
      raise exception 'Solo podés reportar fallas sobre equipos asignados a vos'
        using errcode = 'P0001';
    end if;
  end if;

  return new;
end;
$$;

-- ---------- Conteo de fotos: solo si el que llama ve el ticket ----------

create or replace function public.fotos_de_ticket(p_ticket_id uuid)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  -- Evita que el RPC sirva para enumerar fotos de tickets ajenos.
  if not exists (
    select 1
    from public.tickets t
    where t.id = p_ticket_id
      and (
        t.creado_por = auth.uid()
        or t.tecnico_id = auth.uid()
        or public.mi_rol() = 'admin'
      )
  ) then
    return 0;
  end if;

  return (
    select count(*)::integer
    from public.ticket_fotos f
    where f.ticket_id = p_ticket_id
  );
end;
$$;

-- ---------- Equipos: largo de observaciones (idempotente) ----------

do $$
begin
  alter table public.equipos
    add constraint equipos_observaciones_longitud
    check (observaciones is null or char_length(observaciones) <= 1000);
exception
  when duplicate_object then null;
end $$;

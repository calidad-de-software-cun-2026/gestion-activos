-- 0018_corregir_seguimiento_tecnico.sql
-- Capa: base de datos. Restaura el seguimiento opcional que la 0017 pisó.
--
-- Contexto: la 0014 ya había corregido B-01 (docs/revision-calidad-seguridad.md):
-- el seguimiento es opcional y solo se permite con el ticket En Proceso. La 0017
-- redefinió validar_cambio_ticket() copiando el cuerpo viejo de 0013, que exige
-- fecha_seguimiento para cualquier estado distinto de 'en_proceso'. Eso rompe:
--   - guardar/empezar atención con el ticket Asignado (la fecha viene null);
--   - marcar resuelto (el update de estado no envía fecha_seguimiento).
--
-- Esta migración conserva las reglas nuevas de 0017 (el admin puede cerrar desde
-- abierto/asignado/en_proceso y la baja de equipos cierra sus tickets) y vuelve a
-- la semántica de seguimiento de 0014.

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
        raise exception 'No se puede quitar el técnico de un ticket' using errcode = 'P0001';
      end if;
      if old.estado not in ('abierto', 'asignado', 'en_proceso') or new.estado <> 'asignado' then
        raise exception 'Solo se asignan tickets abiertos, asignados o en proceso, y quedan en "asignado"'
          using errcode = 'P0001';
      end if;
    elsif v_cambia_estado
      and not (
        -- Devolver al técnico o cerrar un ticket resuelto.
        (old.estado = 'resuelto' and new.estado in ('en_proceso', 'cerrado'))
        -- Cerrar/descartar un ticket abierto, asignado o en proceso (0017).
        or (old.estado in ('abierto', 'asignado', 'en_proceso') and new.estado = 'cerrado')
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

  -- Al salir de En Proceso el seguimiento deja de existir (0014). Así el admin
  -- puede cerrar y no queda una fecha pendiente colgada en un ticket resuelto.
  if old.estado = 'en_proceso' and new.estado <> 'en_proceso' then
    new.fecha_seguimiento := null;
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

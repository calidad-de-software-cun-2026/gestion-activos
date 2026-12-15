-- 0011_ticket_seguimiento_fecha.sql
-- Agrega soporte para seguimiento de tickets con una fecha programada.
-- El técnico puede marcar un ticket para seguimiento, lo que impide que se cierre
-- y lo mantiene en estado 'en_proceso'.

alter table public.tickets
  add column fecha_seguimiento date;

comment on column public.tickets.fecha_seguimiento is 'Fecha programada para el siguiente seguimiento del ticket. Si está presente, el ticket no debe cerrarse.';

-- Reforzar el trigger de validación para evitar cerrar tickets con seguimiento pendiente.
create or replace function public.validar_cambio_ticket()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol public.rol_usuario;
begin
  if auth.uid() is not null then
    v_rol := public.mi_rol();

    if v_rol = 'tecnico' then
      -- El técnico puede modificar fecha_seguimiento además de los otros campos.
      if new.equipo_id   is distinct from old.equipo_id
        or new.creado_por  is distinct from old.creado_por
        or new.tecnico_id  is distinct from old.tecnico_id
        or new.descripcion is distinct from old.descripcion
        or new.prioridad   is distinct from old.prioridad
        or new.creado_en   is distinct from old.creado_en
      then
        raise exception 'El técnico no puede modificar campos protegidos del ticket'
          using errcode = 'P0001';
      end if;

      if new.estado is distinct from old.estado
        and not (
          (old.estado = 'asignado'   and new.estado = 'en_proceso')
          or (old.estado = 'en_proceso' and new.estado = 'resuelto')
        )
      then
        raise exception 'Transición de estado no permitida para técnico: % -> %', old.estado, new.estado
          using errcode = 'P0001';
      end if;

      -- Si hay fecha de seguimiento, el estado debe ser 'en_proceso'.
      if new.fecha_seguimiento is not null and new.estado != 'en_proceso' then
        raise exception 'Un ticket con seguimiento pendiente debe estar En Proceso'
          using errcode = 'P0001';
      end if;

    elsif v_rol is distinct from 'admin' then
      raise exception 'Rol no autorizado para actualizar tickets' using errcode = 'P0001';
    end if;

    new.actualizado_por := auth.uid();
  end if;

  -- Regla: No se puede cerrar un ticket si tiene una fecha de seguimiento programada.
  if new.estado = 'cerrado' and new.fecha_seguimiento is not null then
    raise exception 'No se puede cerrar un ticket que tiene un seguimiento pendiente'
      using errcode = 'P0001';
  end if;

  if new.estado = 'cerrado' then
    new.cerrado_en := case when old.estado = 'cerrado' then old.cerrado_en else now() end;
  else
    new.cerrado_en := null;
  end if;

  new.actualizado_en := now();
  return new;
end;
$$;

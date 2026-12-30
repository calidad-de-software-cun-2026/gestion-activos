-- 0014_corregir_seguimiento_tickets.sql
-- Capa: base de datos. Corrige el bloqueo del flujo del técnico (RF-07/RF-08) y
-- endurece las rutas de las fotos.
--
-- Antes: validar_cambio_ticket() exigía fecha_seguimiento para cualquier estado
-- distinto de 'en_proceso'. Eso hacía imposible pasar de 'en_proceso' a 'resuelto'
-- (el cliente envía fecha_seguimiento null) y también guardar la atención mientras
-- el ticket estaba 'asignado'.
--
-- Ahora: el seguimiento es opcional y solo existe mientras el ticket está En Proceso.
-- Al salir de ese estado la base lo limpia, así el administrador puede cerrar.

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

      -- El seguimiento solo se programa mientras el ticket está En Proceso.
      -- La comprobación no depende de que el estado cambie: si el técnico guarda
      -- con el ticket "Asignado", recibe el mensaje en vez de perder la fecha.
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

  -- Anterior: se borraba en cualquier guardado fuera de "En Proceso", y el técnico
  -- perdía la fecha sin aviso al guardar con el ticket "Asignado".
  -- Ahora solo se limpia al salir de "En Proceso", que es lo que permite al admin cerrar.
  if old.estado = 'en_proceso' and new.estado <> 'en_proceso' then
    new.fecha_seguimiento := null;
  end if;

  -- Regla RF-08: cerrado_en lo calcula la BD, nunca el cliente.
  if new.estado = 'cerrado' then
    new.cerrado_en := case when old.estado = 'cerrado' then old.cerrado_en else now() end;
  else
    new.cerrado_en := null;
  end if;

  new.actualizado_en := now();
  return new;
end;
$$;

-- ---------- Fotos: ruta con forma exacta ----------

-- Antes bastaba el prefijo 'tickets/<id>/', que acepta '..' y rutas raras.
-- Ahora la ruta debe ser un nombre de archivo simple dentro de la carpeta del ticket.
drop policy if exists ticket_fotos_insert_tecnico_asignado on public.ticket_fotos;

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
  and ruta ~ ('^tickets/' || ticket_id::text || '/[A-Za-z0-9._-]+$')
  and public.fotos_de_ticket(ticket_id) < 5
);

-- ---------- Storage: el técnico limpia sus archivos huérfanos ----------

-- Si el registro en ticket_fotos falla (por ejemplo, se llegó a 5 fotos), el archivo
-- recién subido queda sin fila. Esta política permite borrar solo dentro de la carpeta
-- de un ticket que el técnico está atendiendo.
drop policy if exists storage_fotos_delete_tecnico_asignado on storage.objects;

create policy storage_fotos_delete_tecnico_asignado
on storage.objects
for delete
to authenticated
using (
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

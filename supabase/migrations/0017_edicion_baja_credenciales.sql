-- 0017_edicion_baja_credenciales.sql
-- Capa: base de datos. Tres cambios de operación:
--   1) Cambio de contraseña obligatorio al primer ingreso (marca en perfiles).
--   2) Al dar de baja un equipo, sus tickets abiertos se cierran solos.
--   3) El admin puede cerrar tickets en cualquier estado no cerrado (lo necesita el punto 2).

-- ---------- 1) Cambio de contraseña obligatorio ----------

-- La marca aplica solo a los usuarios nuevos: el alta crea el perfil con una
-- contraseña temporal y esa persona debe definir la suya al primer ingreso.
-- Los usuarios que ya existían conservan su contraseña y no se ven afectados:
-- la columna nace en false para las filas actuales y el DEFAULT true rige solo
-- para las filas nuevas.
alter table public.perfiles
  add column if not exists debe_cambiar_contrasena boolean not null default false;

alter table public.perfiles
  alter column debe_cambiar_contrasena set default true;

comment on column public.perfiles.debe_cambiar_contrasena is
  'true = usuario nuevo con contraseña temporal; debe cambiarla al primer ingreso';

-- Cada usuario puede actualizar su propia fila (solo la marca de contraseña; el
-- trigger de abajo bloquea cualquier otro cambio).
drop policy if exists perfiles_update_propio on public.perfiles;
create policy perfiles_update_propio
on public.perfiles
for update
to authenticated
using (id = auth.uid())
with check (id = auth.uid());

-- Refuerza las reglas de 0015: un usuario que no es admin solo puede cambiar su
-- marca de contraseña, nunca su nombre, rol ni estado.
create or replace function public.validar_perfil()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admins_activos integer;
begin
  -- Sin usuario autenticado: backend o seed, que ya validaron sus reglas.
  if auth.uid() is null then
    return new;
  end if;

  -- Nadie cambia su propio rol ni se desactiva a sí mismo.
  if new.id = auth.uid() then
    if new.rol is distinct from old.rol then
      raise exception 'No puedes cambiar tu propio rol' using errcode = 'P0001';
    end if;
    if old.activo and not new.activo then
      raise exception 'No puedes desactivarte a ti mismo' using errcode = 'P0001';
    end if;

    -- Lo único que un usuario no admin puede cambiar de sí mismo es la contraseña.
    if public.mi_rol() is distinct from 'admin'
      and (new.nombre is distinct from old.nombre
        or new.creado_en is distinct from old.creado_en)
    then
      raise exception 'Solo puedes cambiar tu contraseña' using errcode = 'P0001';
    end if;
  end if;

  -- Siempre debe quedar al menos un administrador activo.
  if old.rol = 'admin' and old.activo
    and (new.rol <> 'admin' or not new.activo)
  then
    select count(*) into v_admins_activos
    from public.perfiles p
    where p.rol = 'admin' and p.activo and p.id <> new.id;

    if v_admins_activos = 0 then
      raise exception 'Debe existir al menos un administrador activo'
        using errcode = 'P0001';
    end if;
  end if;

  -- Regla RF-02: un técnico con tickets activos no cambia de rol ni se desactiva.
  if old.rol = 'tecnico' and old.activo
    and (new.rol <> 'tecnico' or not new.activo)
    and exists (
      select 1 from public.tickets t
      where t.tecnico_id = new.id
        and t.estado in ('asignado', 'en_proceso')
    )
  then
    raise exception 'El técnico tiene tickets asignados o en proceso; reasigna sus tickets primero'
      using errcode = 'P0001';
  end if;

  -- Regla RF-02: un empleado con equipos no cambia de rol ni se desactiva.
  if old.rol = 'empleado' and old.activo
    and (new.rol <> 'empleado' or not new.activo)
    and exists (
      select 1 from public.equipos e
      where e.asignado_a = new.id
    )
  then
    raise exception 'El empleado tiene equipos asignados; devuelve sus equipos primero'
      using errcode = 'P0001';
  end if;

  return new;
end;
$$;

-- ---------- 2) Cerrar tickets al dar de baja un equipo ----------

-- El admin (y el backend) pueden cerrar un ticket desde cualquier estado no cerrado.
-- Esto también permite cerrar los tickets de un equipo que se da de baja.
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
        -- Devolver al técnico o cerrar un ticket resuelto.
        (old.estado = 'resuelto' and new.estado in ('en_proceso', 'cerrado'))
        -- Cerrar/descartar un ticket abierto, en proceso o asignado (0017).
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

-- El seguimiento deja claro por qué se cerró un ticket.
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
              when new.estado = 'cerrado'
                and exists (
                  select 1 from public.equipos e
                  where e.id = new.equipo_id and e.estado = 'dado_de_baja'
                ) then 'Cerrado por baja del equipo'
              when old.estado = 'resuelto' and new.estado = 'en_proceso' then 'Devuelto al técnico'
              when old.estado = 'abierto' and new.estado = 'cerrado' then 'Cerrado sin atender'
              else 'Cambio de estado'
            end);
  end if;
  return new;
end;
$$;

-- Al pasar un equipo a "dado_de_baja", cierra sus tickets abiertos.
-- security definer: corre con los privilegios del dueño y no depende del rol que
-- hizo el cambio; la regla se aplica también si el cambio llega por el backend.
create or replace function public.cerrar_tickets_al_dar_de_baja()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.estado = 'dado_de_baja' and old.estado is distinct from 'dado_de_baja' then
    update public.tickets
    set estado = 'cerrado'
    where equipo_id = new.id
      and estado <> 'cerrado';
  end if;
  return new;
end;
$$;

revoke execute on function public.cerrar_tickets_al_dar_de_baja() from public, anon, authenticated;

drop trigger if exists trg_cerrar_tickets_al_dar_de_baja on public.equipos;
create trigger trg_cerrar_tickets_al_dar_de_baja
after update of estado on public.equipos
for each row
execute function public.cerrar_tickets_al_dar_de_baja();

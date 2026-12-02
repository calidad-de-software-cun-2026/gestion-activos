-- rls_pruebas.sql
-- Pruebas de seguridad RLS. Ejecutar en una base con migraciones y seed aplicados.
-- Cada prueba simula un usuario con JWT claims y verifica el aislamiento por rol.

begin;

do $$
declare
  v_admin uuid;
  v_tecnico uuid;
  v_tecnico2 uuid;
  v_empleado uuid;
  v_otro_empleado uuid;
  v_ticket_ajeno uuid;
  v_ticket_tecnico uuid;
  v_ticket_en_proceso uuid;
  v_ticket_resuelto uuid;
  v_count integer;
  v_cerrado_en timestamptz;
  v_autor uuid;
begin
  select id into v_admin from auth.users where email = 'admin@prueba.local';
  select id into v_tecnico from auth.users where email = 'tecnico@prueba.local';
  select id into v_tecnico2 from auth.users where email = 'tecnico2@prueba.local';
  select id into v_empleado from auth.users where email = 'empleado@prueba.local';

  if v_admin is null or v_tecnico is null or v_tecnico2 is null or v_empleado is null then
    raise exception 'Faltan usuarios de prueba. Crear usuarios antes de ejecutar seed y pruebas.';
  end if;

  -- Crear un segundo empleado para pruebas de aislamiento.
  insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at, raw_app_meta_data, raw_user_meta_data, is_super_admin)
  values (
    '00000000-0000-0000-0000-000000009999',
    '00000000-0000-0000-0000-000000000000',
    'authenticated',
    'authenticated',
    'otro@prueba.local',
    crypt('prueba123', gen_salt('bf')),
    now(), now(), now(),
    '{"provider":"email","providers":["email"]}',
    '{}',
    false
  )
  on conflict (id) do nothing;
  v_otro_empleado := '00000000-0000-0000-0000-000000009999';

  insert into public.perfiles (id, nombre, rol, activo)
  values (v_otro_empleado, 'Otro Empleado', 'empleado', true)
  on conflict (id) do update set nombre = excluded.nombre, rol = excluded.rol, activo = excluded.activo;

  -- Ticket del otro empleado para caso 1.
  insert into public.tickets (id, equipo_id, creado_por, descripcion, prioridad, estado)
  values (
    '20000000-0000-0000-0000-000000009901',
    '10000000-0000-0000-0000-000000000006',
    v_otro_empleado,
    'Ticket ajeno de prueba',
    'baja',
    'abierto'
  )
  on conflict (id) do update set creado_por = excluded.creado_por;
  v_ticket_ajeno := '20000000-0000-0000-0000-000000009901';

  -- Ticket asignado al técnico para casos 3-6.
  insert into public.tickets (id, equipo_id, creado_por, tecnico_id, actualizado_por, descripcion, prioridad, estado)
  values (
    '20000000-0000-0000-0000-000000009902',
    '10000000-0000-0000-0000-000000000001',
    v_empleado,
    v_tecnico,
    v_admin,
    'Ticket asignado para pruebas RLS',
    'media',
    'asignado'
  )
  on conflict (id) do update
    set creado_por = excluded.creado_por,
        tecnico_id = excluded.tecnico_id,
        actualizado_por = excluded.actualizado_por,
        estado = excluded.estado,
        descripcion = excluded.descripcion,
        prioridad = excluded.prioridad,
        cerrado_en = null;
  v_ticket_tecnico := '20000000-0000-0000-0000-000000009902';

  -- Ticket en proceso del técnico para caso 4.
  insert into public.tickets (id, equipo_id, creado_por, tecnico_id, actualizado_por, descripcion, prioridad, estado)
  values (
    '20000000-0000-0000-0000-000000009903',
    '10000000-0000-0000-0000-000000000002',
    v_empleado,
    v_tecnico,
    v_tecnico,
    'Ticket en proceso para pruebas RLS',
    'media',
    'en_proceso'
  )
  on conflict (id) do update
    set creado_por = excluded.creado_por,
        tecnico_id = excluded.tecnico_id,
        actualizado_por = excluded.actualizado_por,
        estado = excluded.estado,
        descripcion = excluded.descripcion,
        prioridad = excluded.prioridad,
        cerrado_en = null;
  v_ticket_en_proceso := '20000000-0000-0000-0000-000000009903';

  -- Ticket resuelto para caso 7.
  insert into public.tickets (id, equipo_id, creado_por, tecnico_id, actualizado_por, descripcion, prioridad, estado)
  values (
    '20000000-0000-0000-0000-000000009904',
    '10000000-0000-0000-0000-000000000003',
    v_empleado,
    v_tecnico,
    v_tecnico,
    'Ticket resuelto para cierre admin',
    'alta',
    'resuelto'
  )
  on conflict (id) do update
    set creado_por = excluded.creado_por,
        tecnico_id = excluded.tecnico_id,
        actualizado_por = excluded.actualizado_por,
        estado = excluded.estado,
        descripcion = excluded.descripcion,
        prioridad = excluded.prioridad,
        cerrado_en = null;
  v_ticket_resuelto := '20000000-0000-0000-0000-000000009904';

  -- Caso 1: El empleado no ve tickets de otro empleado. (RF-05/RNF-SEG-01)
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', v_empleado::text, 'role', 'authenticated')::text, true);
  select count(*) into v_count from public.tickets where id = v_ticket_ajeno;
  if v_count <> 0 then
    raise exception 'Caso 1 falló: el empleado ve tickets de otro empleado';
  end if;

  -- Caso 2: El empleado no puede crear un ticket con creado_por de otra persona. (RF-05/RNF-SEG-01)
  begin
    insert into public.tickets (equipo_id, creado_por, descripcion, prioridad, estado)
    values ('10000000-0000-0000-0000-000000000006', v_otro_empleado, 'Intento inválido', 'baja', 'abierto');
    raise exception 'Caso 2 falló: el empleado creó ticket con creado_por ajeno';
  exception when others then
    if sqlerrm = 'Caso 2 falló: el empleado creó ticket con creado_por ajeno' then
      raise;
    end if;
  end;

  -- Caso 3: El técnico no puede actualizar un ticket que no tiene asignado. (RF-07/RNF-SEG-01)
  perform set_config('request.jwt.claims', json_build_object('sub', v_tecnico2::text, 'role', 'authenticated')::text, true);
  begin
    update public.tickets set estado = 'en_proceso' where id = v_ticket_tecnico;
    if found then
      raise exception 'Caso 3 falló: técnico actualizó ticket no asignado';
    end if;
  exception when others then
    if sqlerrm = 'Caso 3 falló: técnico actualizó ticket no asignado' then
      raise;
    end if;
  end;

  -- Caso 4: El técnico no puede pasar un ticket de en_proceso a asignado, porque es un retroceso. (RF-07)
  perform set_config('request.jwt.claims', json_build_object('sub', v_tecnico::text, 'role', 'authenticated')::text, true);
  begin
    update public.tickets set estado = 'asignado', actualizado_por = v_tecnico where id = v_ticket_en_proceso;
    raise exception 'Caso 4 falló: el técnico pudo retroceder el ticket';
  exception when others then
    if sqlerrm = 'Caso 4 falló: el técnico pudo retroceder el ticket' then
      raise;
    end if;
  end;

  -- Caso 5: El técnico no puede pasar un ticket a cerrado. (RF-07/RF-08)
  begin
    update public.tickets set estado = 'cerrado', actualizado_por = v_tecnico where id = v_ticket_en_proceso;
    raise exception 'Caso 5 falló: el técnico pudo cerrar el ticket';
  exception when others then
    if sqlerrm = 'Caso 5 falló: el técnico pudo cerrar el ticket' then
      raise;
    end if;
  end;

  -- Caso 6: El técnico no puede cambiar tecnico_id de su ticket. (RF-07/RNF-SEG-01)
  begin
    update public.tickets set tecnico_id = v_tecnico2, actualizado_por = v_tecnico where id = v_ticket_tecnico;
    raise exception 'Caso 6 falló: el técnico pudo cambiar tecnico_id';
  exception when others then
    if sqlerrm = 'Caso 6 falló: el técnico pudo cambiar tecnico_id' then
      raise;
    end if;
  end;

  -- Caso 7: El admin sí puede cerrar un ticket, y cerrado_en queda lleno. (RF-08)
  perform set_config('request.jwt.claims', json_build_object('sub', v_admin::text, 'role', 'authenticated')::text, true);
  update public.tickets set estado = 'cerrado', actualizado_por = v_admin where id = v_ticket_resuelto;
  select cerrado_en into v_cerrado_en from public.tickets where id = v_ticket_resuelto;
  if v_cerrado_en is null then
    raise exception 'Caso 7 falló: admin cerró ticket pero cerrado_en es null';
  end if;

  -- Caso 8: Al cambiar de estado se crea una fila en ticket_eventos con autor_id correcto. (RNF-AUD-01)
  select e.autor_id into v_autor
  from public.ticket_eventos e
  where e.ticket_id = v_ticket_resuelto and e.estado_nuevo = 'cerrado'
  order by e.creado_en desc
  limit 1;
  if v_autor is distinct from v_admin then
    raise exception 'Caso 8 falló: evento no registrado con autor correcto';
  end if;

  -- Caso 9: Un usuario con activo = false no ve equipos. (RNF-SEG-01)
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', v_admin::text, 'role', 'authenticated')::text, true);
  update public.perfiles set activo = false where id = v_empleado;
  perform set_config('request.jwt.claims', json_build_object('sub', v_empleado::text, 'role', 'authenticated')::text, true);
  select count(*) into v_count from public.equipos;
  if v_count <> 0 then
    raise exception 'Caso 9 falló: usuario inactivo puede ver equipos';
  end if;
  perform set_config('request.jwt.claims', json_build_object('sub', v_admin::text, 'role', 'authenticated')::text, true);
  update public.perfiles set activo = true where id = v_empleado;

  -- Caso 10: anon no ve nada en ninguna tabla. (RNF-SEG-01)
  perform set_config('role', 'anon', true);
  perform set_config('request.jwt.claims', '', true);

  begin
    select count(*) into v_count from public.perfiles;
    if v_count <> 0 then raise exception 'Caso 10 falló: anon ve perfiles'; end if;
  exception when insufficient_privilege then
    null;
  end;
  begin
    select count(*) into v_count from public.equipos;
    if v_count <> 0 then raise exception 'Caso 10 falló: anon ve equipos'; end if;
  exception when insufficient_privilege then
    null;
  end;
  begin
    select count(*) into v_count from public.tickets;
    if v_count <> 0 then raise exception 'Caso 10 falló: anon ve tickets'; end if;
  exception when insufficient_privilege then
    null;
  end;
  begin
    select count(*) into v_count from public.ticket_eventos;
    if v_count <> 0 then raise exception 'Caso 10 falló: anon ve ticket_eventos'; end if;
  exception when insufficient_privilege then
    null;
  end;
  begin
    select count(*) into v_count from public.ticket_fotos;
    if v_count <> 0 then raise exception 'Caso 10 falló: anon ve ticket_fotos'; end if;
  exception when insufficient_privilege then
    null;
  end;
  begin
    select count(*) into v_count from public.mantenimientos;
    if v_count <> 0 then raise exception 'Caso 10 falló: anon ve mantenimientos'; end if;
  exception when insufficient_privilege then
    null;
  end;

  raise notice 'TODAS LAS PRUEBAS RLS PASARON';
end;
$$;

rollback;

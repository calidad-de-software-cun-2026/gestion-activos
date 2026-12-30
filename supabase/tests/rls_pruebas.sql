-- rls_pruebas.sql
-- Capa: base de datos (pruebas). Verifica RLS y triggers de negocio simulando cada rol.
-- Requiere migraciones + usuarios de prueba + seed. Todo corre en una transacción y se deshace al final.
-- Errores esperados: 42501 = bloqueado por RLS/permisos; P0001 = bloqueado por regla de negocio (trigger).

begin;

do $$
declare
  v_admin       uuid;
  v_tecnico     uuid;
  v_tecnico2    uuid;
  v_empleado    uuid;
  v_otro        uuid := '00000000-0000-0000-0000-000000009999';
  t_ajeno       uuid := '20000000-0000-0000-0000-000000009901';
  t_asignado    uuid := '20000000-0000-0000-0000-000000009902';
  t_en_proceso  uuid := '20000000-0000-0000-0000-000000009903';
  t_resuelto    uuid := '20000000-0000-0000-0000-000000009904';
  v_count       integer;
  v_ts          timestamptz;
  v_uuid        uuid;
  v_estado      public.estado_ticket;
  v_nuevo       uuid;
begin
  -- ---------- Preparación (como postgres) ----------
  select id into v_admin    from auth.users where email = 'admin@prueba.local';
  select id into v_tecnico  from auth.users where email = 'tecnico@prueba.local';
  select id into v_tecnico2 from auth.users where email = 'tecnico2@prueba.local';
  select id into v_empleado from auth.users where email = 'empleado@prueba.local';
  if v_admin is null or v_tecnico is null or v_tecnico2 is null or v_empleado is null then
    raise exception 'Faltan usuarios de prueba. Crearlos y correr el seed antes de estas pruebas.';
  end if;

  -- Segundo empleado para probar aislamiento (se deshace con el rollback).
  insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at,
                          created_at, updated_at, raw_app_meta_data, raw_user_meta_data, is_super_admin)
  values (v_otro, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
          'otro@prueba.local', '', now(), now(), now(),
          '{"provider":"email","providers":["email"]}', '{}', false)
  on conflict (id) do nothing;
  insert into public.perfiles (id, nombre, rol) values (v_otro, 'Otro Empleado', 'empleado')
  on conflict (id) do nothing;

  insert into public.tickets (id, equipo_id, creado_por, tecnico_id, descripcion, estado) values
    (t_ajeno,      '10000000-0000-0000-0000-000000000006', v_otro,     null,      'Ticket ajeno',      'abierto'),
    (t_asignado,   '10000000-0000-0000-0000-000000000001', v_empleado, v_tecnico, 'Ticket asignado',   'asignado'),
    (t_en_proceso, '10000000-0000-0000-0000-000000000002', v_empleado, v_tecnico, 'Ticket en proceso', 'en_proceso'),
    (t_resuelto,   '10000000-0000-0000-0000-000000000003', v_empleado, v_tecnico, 'Ticket resuelto',   'resuelto');

  perform set_config('role', 'authenticated', true);

  -- ---------- EMPLEADO ----------
  perform set_config('request.jwt.claims', json_build_object('sub', v_empleado, 'role', 'authenticated')::text, true);

  -- Caso 1 (RNF-SEG-01): el empleado no ve tickets de otro empleado.
  select count(*) into v_count from public.tickets where id = t_ajeno;
  if v_count <> 0 then raise exception 'Caso 1 falló: el empleado ve tickets ajenos'; end if;

  -- Caso 2 (RF-05): el empleado no crea tickets a nombre de otra persona.
  -- Se usa un equipo propio para que la regla de RLS (creado_por) sea la que bloquee.
  begin
    insert into public.tickets (equipo_id, creado_por, descripcion)
    values ('10000000-0000-0000-0000-000000000001', v_otro, 'Intento inválido');
    raise exception 'Caso 2 falló: creó ticket con creado_por ajeno';
  exception when insufficient_privilege then null;  -- 42501: RLS lo bloqueó
  end;

  -- Caso 13 (RF-05): el empleado SÍ crea su ticket; la BD pone fechas y deja un evento.
  insert into public.tickets (equipo_id, creado_por, descripcion, prioridad, creado_en)
  values ('10000000-0000-0000-0000-000000000001', v_empleado, 'Ticket válido', 'alta', '2000-01-01')
  returning id, creado_en into v_nuevo, v_ts;
  if v_ts < now() - interval '1 minute' then
    raise exception 'Caso 13 falló: el cliente pudo falsear creado_en';
  end if;
  select count(*) into v_count from public.ticket_eventos where ticket_id = v_nuevo and estado_nuevo = 'abierto';
  if v_count <> 1 then raise exception 'Caso 13 falló: no se registró el evento de creación'; end if;

  -- Caso 20 (RF-05): no se reporta una falla de un equipo dado de baja (EQ-0005).
  begin
    insert into public.tickets (equipo_id, creado_por, descripcion)
    values ('10000000-0000-0000-0000-000000000005', v_empleado, 'La impresora no imprime');
    raise exception 'Caso 20 falló: creó ticket de un equipo dado de baja';
  exception when raise_exception then
    if sqlerrm like 'Caso 20%' then raise; end if;
  end;

  -- Caso 22 (RF-05): la descripción necesita al menos 10 caracteres (0008).
  begin
    insert into public.tickets (equipo_id, creado_por, descripcion)
    values ('10000000-0000-0000-0000-000000000001', v_empleado, '   x   ');
    raise exception 'Caso 22 falló: aceptó una descripción de 1 carácter';
  exception when raise_exception then
    if sqlerrm like 'Caso 22%' then raise; end if;
  end;

  -- Caso 33 (RF-05): el empleado solo reporta fallas de equipos asignados a él (EQ-0006 no es suyo).
  begin
    insert into public.tickets (equipo_id, creado_por, descripcion)
    values ('10000000-0000-0000-0000-000000000006', v_empleado, 'Falla en equipo ajeno');
    raise exception 'Caso 33 falló: reportó una falla de un equipo ajeno';
  exception when raise_exception then
    if sqlerrm like 'Caso 33%' then raise; end if;
  end;

  -- ---------- TÉCNICO ----------
  -- Caso 3 (RNF-SEG-01): un técnico no actualiza tickets que no tiene asignados (0 filas afectadas).
  perform set_config('request.jwt.claims', json_build_object('sub', v_tecnico2, 'role', 'authenticated')::text, true);
  update public.tickets set estado = 'en_proceso' where id = t_asignado;
  get diagnostics v_count = row_count;
  if v_count <> 0 then raise exception 'Caso 3 falló: técnico actualizó un ticket ajeno'; end if;

  perform set_config('request.jwt.claims', json_build_object('sub', v_tecnico, 'role', 'authenticated')::text, true);

  -- Caso 4 (RF-07): el técnico no retrocede en_proceso -> asignado.
  begin
    update public.tickets set estado = 'asignado' where id = t_en_proceso;
    raise exception 'Caso 4 falló: el técnico retrocedió el ticket';
  exception when raise_exception then
    if sqlerrm like 'Caso 4%' then raise; end if;  -- P0001 del trigger = esperado
  end;

  -- Caso 5 (RF-07, RF-08): el técnico no cierra tickets.
  begin
    update public.tickets set estado = 'cerrado' where id = t_resuelto;
    raise exception 'Caso 5 falló: el técnico cerró el ticket';
  exception when raise_exception then
    if sqlerrm like 'Caso 5%' then raise; end if;
  end;

  -- Caso 6 (RF-07): el técnico no se quita el ticket ni se lo pasa a otro.
  begin
    update public.tickets set tecnico_id = v_tecnico2 where id = t_asignado;
    raise exception 'Caso 6 falló: el técnico cambió tecnico_id';
  exception
    when raise_exception then if sqlerrm like 'Caso 6%' then raise; end if;
    when insufficient_privilege then null;
  end;

  -- Caso 12 (RF-07): el técnico SÍ avanza asignado -> en_proceso con diagnóstico,
  -- y actualizado_por queda con su id aunque mande otro.
  update public.tickets
     set estado = 'en_proceso', diagnostico = 'Revisión inicial', actualizado_por = v_admin
   where id = t_asignado
  returning estado, actualizado_por into v_estado, v_uuid;
  if v_estado is distinct from 'en_proceso' or v_uuid is distinct from v_tecnico then
    raise exception 'Caso 12 falló: transición válida rechazada o autor falseado';
  end if;

  -- Caso 14 (RF-08): el técnico no escribe cerrado_en a mano.
  update public.tickets set cerrado_en = now() where id = t_asignado returning cerrado_en into v_ts;
  if v_ts is not null then raise exception 'Caso 14 falló: el técnico escribió cerrado_en'; end if;

  -- ---------- ADMIN ----------
  perform set_config('request.jwt.claims', json_build_object('sub', v_admin, 'role', 'authenticated')::text, true);

  -- Caso 7 (RF-08): el admin cierra un ticket y la BD llena cerrado_en.
  update public.tickets set estado = 'cerrado' where id = t_resuelto returning cerrado_en into v_ts;
  if v_ts is null then raise exception 'Caso 7 falló: cerrado_en quedó vacío'; end if;

  -- Caso 8 (RNF-AUD-01): el cierre queda en ticket_eventos con el admin como autor.
  select autor_id into v_uuid from public.ticket_eventos
   where ticket_id = t_resuelto and estado_nuevo = 'cerrado'
   order by creado_en desc limit 1;
  if v_uuid is distinct from v_admin then raise exception 'Caso 8 falló: evento sin autor correcto'; end if;

  -- Caso 15 (RF-08): un ticket cerrado no lo modifica nadie, ni el admin.
  begin
    update public.tickets set prioridad = 'baja' where id = t_resuelto;
    raise exception 'Caso 15 falló: el admin modificó un ticket cerrado';
  exception when raise_exception then
    if sqlerrm like 'Caso 15%' then raise; end if;
  end;

  -- Caso 16 (RF-06): no se asigna un ticket a alguien que no es técnico.
  begin
    update public.tickets set tecnico_id = v_empleado, estado = 'asignado' where id = t_ajeno;
    raise exception 'Caso 16 falló: asignó el ticket a un empleado';
  exception when raise_exception then
    if sqlerrm like 'Caso 16%' then raise; end if;
  end;

  -- Caso 17 (RF-06, RNF-AUD-01): el admin asigna un técnico y queda el evento.
  update public.tickets set tecnico_id = v_tecnico2, estado = 'asignado' where id = t_ajeno
  returning estado into v_estado;
  select count(*) into v_count from public.ticket_eventos
   where ticket_id = t_ajeno and nota = 'Técnico asignado' and autor_id = v_admin;
  if v_estado is distinct from 'asignado' or v_count <> 1 then
    raise exception 'Caso 17 falló: asignación válida rechazada o sin evento';
  end if;

  -- Caso 18 (RF-08): el admin no cierra un ticket que sigue en proceso.
  begin
    update public.tickets set estado = 'cerrado' where id = t_en_proceso;
    raise exception 'Caso 18 falló: cerró un ticket en proceso';
  exception when raise_exception then
    if sqlerrm like 'Caso 18%' then raise; end if;
  end;

  -- ---------- TÉCNICO (después del cierre) ----------
  perform set_config('request.jwt.claims', json_build_object('sub', v_tecnico, 'role', 'authenticated')::text, true);

  -- Caso 19 (RF-07): no se marca resuelto sin diagnóstico y solución.
  -- Se envía fecha_seguimiento para que este caso valide el diagnóstico/solución y no la
  -- regla de fecha obligatoria del técnico (0013), que si no lo taparía.
  begin
    update public.tickets
       set estado = 'resuelto', diagnostico = 'Falla de fuente', solucion = ' ',
           fecha_seguimiento = current_date
     where id = t_en_proceso;
    raise exception 'Caso 19 falló: resolvió sin solución';
  exception when raise_exception then
    if sqlerrm like 'Caso 19%' then raise; end if;
  end;

  -- Caso 21 (RF-07): no se suben fotos a un ticket cerrado.
  begin
    insert into public.ticket_fotos (ticket_id, ruta)
    values (t_resuelto, 'tickets/' || t_resuelto::text || '/foto.jpg');
    raise exception 'Caso 21 falló: subió foto a un ticket cerrado';
  exception when insufficient_privilege then null;
  end;

  -- ---------- MANTENIMIENTOS, HISTORIAL Y REPORTES (0009) ----------
  perform set_config('request.jwt.claims', json_build_object('sub', v_tecnico, 'role', 'authenticated')::text, true);

  -- Caso 23 (RF-09): un técnico no registra mantenimientos a nombre de otro técnico.
  begin
    insert into public.mantenimientos (equipo_id, tecnico_id, tipo)
    values ('10000000-0000-0000-0000-000000000006', v_tecnico2, 'preventivo');
    raise exception 'Caso 23 falló: registró a nombre de otro técnico';
  exception when insufficient_privilege then null;
  end;

  -- Caso 24 (RF-09): la fecha no puede ser futura.
  begin
    insert into public.mantenimientos (equipo_id, tecnico_id, tipo, fecha)
    values ('10000000-0000-0000-0000-000000000006', v_tecnico, 'preventivo', current_date + 1);
    raise exception 'Caso 24 falló: aceptó una fecha futura';
  exception when raise_exception then
    if sqlerrm like 'Caso 24%' then raise; end if;
  end;

  -- Caso 25 (RF-09): no se registran mantenimientos de un equipo dado de baja (EQ-0005).
  begin
    insert into public.mantenimientos (equipo_id, tecnico_id, tipo)
    values ('10000000-0000-0000-0000-000000000005', v_tecnico, 'correctivo');
    raise exception 'Caso 25 falló: registró mantenimiento de un equipo dado de baja';
  exception when raise_exception then
    if sqlerrm like 'Caso 25%' then raise; end if;
  end;

  -- Caso 26 (RF-09): el técnico registra el suyo y la BD guarda quién lo registró.
  insert into public.mantenimientos (equipo_id, tecnico_id, tipo, observaciones)
  values ('10000000-0000-0000-0000-000000000006', v_tecnico, 'correctivo', '  Cambio de cable  ')
  returning registrado_por into v_uuid;
  if v_uuid is distinct from v_tecnico then
    raise exception 'Caso 26 falló: registrado_por no es el técnico';
  end if;

  -- Caso 31 (RF-10): el técnico 2 ve en el historial tickets que no son suyos (soluciones previas).
  perform set_config('request.jwt.claims', json_build_object('sub', v_tecnico2, 'role', 'authenticated')::text, true);
  select count(*) into v_count from public.historial_equipo('10000000-0000-0000-0000-000000000001')
  where referencia = t_asignado;
  if v_count <> 1 then raise exception 'Caso 31 falló: el técnico no ve el historial completo'; end if;

  -- Caso 27 (RF-09): el responsable debe ser un técnico, aunque lo registre el admin.
  perform set_config('request.jwt.claims', json_build_object('sub', v_admin, 'role', 'authenticated')::text, true);
  begin
    insert into public.mantenimientos (equipo_id, tecnico_id, tipo)
    values ('10000000-0000-0000-0000-000000000006', v_empleado, 'preventivo');
    raise exception 'Caso 27 falló: aceptó a un empleado como responsable';
  exception when raise_exception then
    if sqlerrm like 'Caso 27%' then raise; end if;
  end;

  -- Caso 32 (RF-11): el resumen de reportes solo lo llama el backend, no un usuario.
  begin
    perform public.reporte_resumen(30);
    raise exception 'Caso 32 falló: un usuario ejecutó reporte_resumen';
  exception when insufficient_privilege then null;
  end;

  perform set_config('request.jwt.claims', json_build_object('sub', v_empleado, 'role', 'authenticated')::text, true);

  -- Caso 28 (RF-09): un empleado no registra mantenimientos.
  begin
    insert into public.mantenimientos (equipo_id, tecnico_id, tipo)
    values ('10000000-0000-0000-0000-000000000001', v_tecnico, 'preventivo');
    raise exception 'Caso 28 falló: un empleado registró un mantenimiento';
  exception when insufficient_privilege then null;
  end;

  -- Caso 29 (RF-10): un empleado no ve el historial de un equipo que no tiene asignado (EQ-0006).
  begin
    perform 1 from public.historial_equipo('10000000-0000-0000-0000-000000000006');
    raise exception 'Caso 29 falló: el empleado vio el historial de un equipo ajeno';
  exception when insufficient_privilege then null;
  end;

  -- Caso 30 (RF-10): en el historial de su equipo, el empleado solo ve los tickets que creó.
  perform set_config('role', 'postgres', true);
  insert into public.tickets (equipo_id, creado_por, descripcion)
  values ('10000000-0000-0000-0000-000000000001', v_otro, 'Ticket de otra persona sobre EQ-0001');
  perform set_config('role', 'authenticated', true);
  -- (Se busca por el texto: un join con tickets lo ocultaría el propio RLS y la prueba no diría nada.)
  select count(*) into v_count from public.historial_equipo('10000000-0000-0000-0000-000000000001') h
  where h.origen = 'ticket' and h.titulo like 'Ticket de otra persona%';
  if v_count <> 0 then raise exception 'Caso 30 falló: el empleado ve tickets ajenos en el historial'; end if;

  -- ---------- USUARIO INACTIVO ----------
  -- La desactivación es preparación: corre como postgres (con el rol anterior, RLS la ignoraría en silencio).
  perform set_config('role', 'postgres', true);
  update public.perfiles set activo = false where id = v_empleado;
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', v_empleado, 'role', 'authenticated')::text, true);

  -- Caso 9 (RF-02): un usuario desactivado no ve equipos.
  select count(*) into v_count from public.equipos;
  if v_count <> 0 then raise exception 'Caso 9 falló: usuario inactivo ve equipos'; end if;

  -- Caso 11 (RF-02): un usuario desactivado tampoco ve sus propios tickets.
  select count(*) into v_count from public.tickets;
  if v_count <> 0 then raise exception 'Caso 11 falló: usuario inactivo ve sus tickets'; end if;

  -- ---------- ANÓNIMO ----------
  -- Caso 10 (RNF-SEG-01): sin sesión no se lee ninguna tabla.
  perform set_config('role', 'anon', true);
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  begin perform 1 from public.perfiles;       raise exception 'Caso 10 falló: anon lee perfiles';       exception when insufficient_privilege then null; end;
  begin perform 1 from public.equipos;        raise exception 'Caso 10 falló: anon lee equipos';        exception when insufficient_privilege then null; end;
  begin perform 1 from public.tickets;        raise exception 'Caso 10 falló: anon lee tickets';        exception when insufficient_privilege then null; end;
  begin perform 1 from public.ticket_eventos; raise exception 'Caso 10 falló: anon lee ticket_eventos'; exception when insufficient_privilege then null; end;
  begin perform 1 from public.ticket_fotos;   raise exception 'Caso 10 falló: anon lee ticket_fotos';   exception when insufficient_privilege then null; end;
  begin perform 1 from public.mantenimientos; raise exception 'Caso 10 falló: anon lee mantenimientos'; exception when insufficient_privilege then null; end;

  raise notice 'TODAS LAS PRUEBAS RLS PASARON (33 casos)';
end;
$$;

rollback;

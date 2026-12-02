-- 0001_esquema_inicial.sql
-- Crea el esquema inicial: tipos, tablas, índices, funciones y triggers de negocio.

-- Extensiones necesarias
create extension if not exists pgcrypto;

-- Tipos enumerados
create type rol_usuario as enum ('admin', 'tecnico', 'empleado');
create type estado_equipo as enum ('disponible', 'asignado', 'en_mantenimiento', 'dado_de_baja');
create type estado_ticket as enum ('abierto', 'asignado', 'en_proceso', 'resuelto', 'cerrado');
create type prioridad_ticket as enum ('baja', 'media', 'alta', 'critica');

-- Tabla de perfiles (vinculada a auth.users)
create table public.perfiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nombre text not null,
  rol rol_usuario not null,
  activo boolean not null default true,
  creado_en timestamptz not null default now()
);

-- Tabla de equipos
create table public.equipos (
  id uuid primary key default gen_random_uuid(),
  codigo text not null unique,
  tipo text not null,
  marca text not null,
  modelo text not null,
  serie text not null,
  estado estado_equipo not null default 'disponible',
  asignado_a uuid references public.perfiles(id),
  creado_en timestamptz not null default now()
);

-- Tabla de tickets
create table public.tickets (
  id uuid primary key default gen_random_uuid(),
  equipo_id uuid not null references public.equipos(id),
  creado_por uuid not null references public.perfiles(id),
  tecnico_id uuid references public.perfiles(id),
  actualizado_por uuid references public.perfiles(id),
  descripcion text not null,
  prioridad prioridad_ticket not null default 'media',
  estado estado_ticket not null default 'abierto',
  creado_en timestamptz not null default now(),
  actualizado_en timestamptz not null default now(),
  cerrado_en timestamptz
);

-- Tabla de eventos de ticket (historial)
create table public.ticket_eventos (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.tickets(id) on delete cascade,
  autor_id uuid references public.perfiles(id),
  estado_anterior estado_ticket,
  estado_nuevo estado_ticket not null,
  nota text,
  creado_en timestamptz not null default now()
);

-- Tabla de fotos de ticket
create table public.ticket_fotos (
  id uuid primary key default gen_random_uuid(),
  ticket_id uuid not null references public.tickets(id) on delete cascade,
  ruta text not null,
  creado_en timestamptz not null default now()
);

-- Tabla de mantenimientos
create table public.mantenimientos (
  id uuid primary key default gen_random_uuid(),
  equipo_id uuid not null references public.equipos(id),
  tecnico_id uuid not null references public.perfiles(id),
  descripcion text not null,
  fecha timestamptz not null default now()
);

-- Índices
create index idx_equipos_asignado_a on public.equipos(asignado_a);
create index idx_tickets_equipo_id on public.tickets(equipo_id);
create index idx_tickets_creado_por on public.tickets(creado_por);
create index idx_tickets_tecnico_id on public.tickets(tecnico_id);
create index idx_tickets_estado on public.tickets(estado);
create index idx_ticket_eventos_ticket_id on public.ticket_eventos(ticket_id);
create index idx_ticket_fotos_ticket_id on public.ticket_fotos(ticket_id);
create index idx_mantenimientos_equipo_id on public.mantenimientos(equipo_id);

-- Función auxiliar: obtiene el rol del usuario autenticado si está activo.
create or replace function public.mi_rol()
returns public.rol_usuario
language sql
stable
security definer
set search_path = ''
as $$
  select p.rol
  from public.perfiles p
  where p.id = auth.uid()
    and p.activo = true;
$$;

-- Función de validación de cambios en tickets.
-- Regla RF-07: el técnico no retrocede ni cierra tickets.
-- Regla RF-08: solo el admin puede cerrar tickets.
create or replace function public.validar_cambio_ticket()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol public.rol_usuario;
begin
  -- El backend con llave secreta opera sin auth.uid(); deja pasar.
  if auth.uid() is null then
    if new.estado = 'cerrado' then
      new.cerrado_en := now();
    elsif old.estado = 'cerrado' and new.estado is distinct from 'cerrado' then
      new.cerrado_en := null;
    end if;
    new.actualizado_en := now();
    return new;
  end if;

  v_rol := public.mi_rol();

  if v_rol = 'tecnico' then
    -- El técnico no puede modificar campos no permitidos.
    if new.equipo_id is distinct from old.equipo_id
      or new.creado_por is distinct from old.creado_por
      or new.tecnico_id is distinct from old.tecnico_id
      or new.descripcion is distinct from old.descripcion
      or new.prioridad is distinct from old.prioridad
      or new.creado_en is distinct from old.creado_en
    then
      raise exception 'El técnico no puede modificar campos protegidos del ticket';
    end if;

    -- Regla RF-07: el técnico no retrocede ni cierra tickets.
    if new.estado is distinct from old.estado then
      if not (
        (old.estado = 'asignado' and new.estado = 'en_proceso')
        or (old.estado = 'en_proceso' and new.estado = 'resuelto')
      ) then
        raise exception 'Transición de estado no permitida para técnico: % -> %', old.estado, new.estado;
      end if;
    end if;

  elsif v_rol = 'admin' then
    -- Regla RF-08: solo el admin puede cerrar tickets.
    null;
  else
    raise exception 'Rol no autorizado para actualizar tickets';
  end if;

  if new.estado = 'cerrado' then
    new.cerrado_en := now();
  elsif old.estado = 'cerrado' and new.estado is distinct from 'cerrado' then
    new.cerrado_en := null;
  end if;

  new.actualizado_en := now();
  return new;
end;
$$;

create trigger trg_validar_cambio_ticket
before update on public.tickets
for each row
execute function public.validar_cambio_ticket();

-- Función de registro de eventos de ticket.
-- Regla RNF-AUD-01: registrar eventos de cambio de estado con autor y fecha.
create or replace function public.registrar_evento_ticket()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_autor uuid;
begin
  v_autor := coalesce(auth.uid(), new.actualizado_por);

  if tg_op = 'INSERT' then
    insert into public.ticket_eventos (ticket_id, autor_id, estado_anterior, estado_nuevo, nota)
    values (new.id, v_autor, null, new.estado, 'Ticket creado');
    return new;
  end if;

  if tg_op = 'UPDATE' and new.estado is distinct from old.estado then
    insert into public.ticket_eventos (ticket_id, autor_id, estado_anterior, estado_nuevo, nota)
    values (new.id, v_autor, old.estado, new.estado, 'Cambio de estado');
  end if;

  return new;
end;
$$;

create trigger trg_registrar_evento_ticket_insert
after insert on public.tickets
for each row
execute function public.registrar_evento_ticket();

create trigger trg_registrar_evento_ticket_update
after update on public.tickets
for each row
execute function public.registrar_evento_ticket();

-- Permisos explícitos. La seguridad real la da RLS.
revoke all on all tables in schema public from anon;
grant select, insert, update, delete on public.perfiles to authenticated;
grant select, insert, update, delete on public.equipos to authenticated;
grant select, insert, update, delete on public.tickets to authenticated;
grant select, insert, update, delete on public.ticket_eventos to authenticated;
grant select, insert, update, delete on public.ticket_fotos to authenticated;
grant select, insert, update, delete on public.mantenimientos to authenticated;
grant usage on all sequences in schema public to authenticated;

-- 0001_esquema_inicial.sql
-- Capa: base de datos. Crea tipos, tablas, índices, funciones y triggers de negocio.
-- Orden: tipos -> tablas -> índices -> funciones -> triggers -> permisos.

-- ---------- Tipos enumerados ----------

-- Roles posibles de un usuario dentro del sistema.
create type public.rol_usuario as enum ('admin', 'tecnico', 'empleado');

-- Estados por los que pasa un equipo durante su vida útil.
create type public.estado_equipo as enum ('disponible', 'asignado', 'en_mantenimiento', 'dado_de_baja');

-- Estados de un ticket, en el orden en que normalmente avanzan.
create type public.estado_ticket as enum ('abierto', 'asignado', 'en_proceso', 'resuelto', 'cerrado');

create type public.prioridad_ticket as enum ('baja', 'media', 'alta');
create type public.tipo_mantenimiento as enum ('preventivo', 'correctivo');

-- ---------- Tablas ----------

-- Perfiles: extiende auth.users. Supabase Auth guarda correo y contraseña; aquí va el rol.
-- NUNCA guardar el rol en user_metadata: el usuario puede editarlo.
create table public.perfiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  nombre     text not null,
  rol        public.rol_usuario not null default 'empleado',
  activo     boolean not null default true,   -- false = no puede usar el sistema
  creado_en  timestamptz not null default now()
);

-- Equipos: inventario. El código es lo único que va dentro del QR.
create table public.equipos (
  id          uuid primary key default gen_random_uuid(),
  codigo      text not null unique,            -- ej: EQ-0001
  tipo        text not null,                   -- Portátil, impresora, monitor...
  marca       text,
  modelo      text,
  serial      text unique,
  ubicacion   text,
  estado      public.estado_equipo not null default 'disponible',
  asignado_a  uuid references public.perfiles(id),  -- empleado que lo usa (puede ser null)
  creado_en   timestamptz not null default now()
);

-- Tickets: reporte de falla de un equipo.
create table public.tickets (
  id               uuid primary key default gen_random_uuid(),
  equipo_id        uuid not null references public.equipos(id),
  creado_por       uuid not null references public.perfiles(id),  -- empleado que reportó
  tecnico_id       uuid references public.perfiles(id),           -- null hasta que el admin asigne
  actualizado_por  uuid references public.perfiles(id),           -- último que lo modificó
  descripcion      text not null,
  prioridad        public.prioridad_ticket not null default 'media',
  estado           public.estado_ticket not null default 'abierto',
  diagnostico      text,                                          -- lo escribe el técnico
  solucion         text,                                          -- lo escribe el técnico
  fecha_atencion   date,                                          -- fecha que programa el técnico
  creado_en        timestamptz not null default now(),
  actualizado_en   timestamptz not null default now(),
  cerrado_en       timestamptz                                    -- lo pone la BD al cerrar
);

-- Seguimiento: cada cambio de estado de un ticket con autor y fecha.
create table public.ticket_eventos (
  id               uuid primary key default gen_random_uuid(),
  ticket_id        uuid not null references public.tickets(id) on delete cascade,
  autor_id         uuid references public.perfiles(id),
  estado_anterior  public.estado_ticket,
  estado_nuevo     public.estado_ticket not null,
  nota             text,
  creado_en        timestamptz not null default now()
);

-- Fotos del soporte. El archivo vive en Storage; aquí solo la ruta.
create table public.ticket_fotos (
  id         uuid primary key default gen_random_uuid(),
  ticket_id  uuid not null references public.tickets(id) on delete cascade,
  ruta       text not null,   -- ej: tickets/<ticket_id>/1733000000000.jpg
  creado_en  timestamptz not null default now()
);

-- Mantenimientos preventivos o correctivos hechos a un equipo.
create table public.mantenimientos (
  id             uuid primary key default gen_random_uuid(),
  equipo_id      uuid not null references public.equipos(id) on delete cascade,
  tecnico_id     uuid not null references public.perfiles(id),
  tipo           public.tipo_mantenimiento not null,
  fecha          date not null default current_date,
  observaciones  text,
  creado_en      timestamptz not null default now()
);

-- ---------- Índices (búsquedas comunes y llaves foráneas) ----------
create index idx_equipos_asignado_a        on public.equipos(asignado_a);
create index idx_tickets_equipo_id         on public.tickets(equipo_id);
create index idx_tickets_creado_por        on public.tickets(creado_por);
create index idx_tickets_tecnico_estado    on public.tickets(tecnico_id, estado);
create index idx_tickets_actualizado_por   on public.tickets(actualizado_por);
create index idx_ticket_eventos_ticket_id  on public.ticket_eventos(ticket_id);
create index idx_ticket_eventos_autor_id   on public.ticket_eventos(autor_id);
create index idx_ticket_fotos_ticket_id    on public.ticket_fotos(ticket_id);
create index idx_mantenimientos_equipo_id  on public.mantenimientos(equipo_id);
create index idx_mantenimientos_tecnico_id on public.mantenimientos(tecnico_id);

-- ---------- Función auxiliar de rol ----------

-- Devuelve el rol del usuario que hace la consulta, o null si no existe o está inactivo.
-- La usan las políticas RLS. security definer para que no choque con el RLS de perfiles.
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
    and p.activo;
$$;

-- ---------- Triggers de tickets ----------

-- Normaliza un ticket nuevo creado desde un cliente: el usuario no elige fechas ni autor.
-- El backend y el seed (auth.uid() null) pueden mandar sus propios valores.
create or replace function public.preparar_ticket_nuevo()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is not null then
    new.creado_en       := now();
    new.actualizado_en  := now();
    new.actualizado_por := auth.uid();
    new.cerrado_en      := null;
  end if;
  return new;
end;
$$;

create trigger trg_preparar_ticket_nuevo
before insert on public.tickets
for each row
execute function public.preparar_ticket_nuevo();

-- Valida cada cambio de un ticket según el rol de quien lo hace.
-- Regla RF-07: el técnico solo avanza asignado -> en_proceso -> resuelto; no retrocede ni cierra.
-- Regla RF-08: solo el admin cierra tickets.
create or replace function public.validar_cambio_ticket()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_rol public.rol_usuario;
begin
  -- Sin auth.uid() es el backend con la llave secreta o el seed: ya validó sus reglas.
  if auth.uid() is not null then
    v_rol := public.mi_rol();

    if v_rol = 'tecnico' then
      -- Regla RF-07: el técnico solo toca estado, diagnóstico, solución y fecha de atención.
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

      -- Regla RF-07: el técnico no retrocede ni cierra tickets.
      if new.estado is distinct from old.estado
        and not (
          (old.estado = 'asignado'   and new.estado = 'en_proceso')
          or (old.estado = 'en_proceso' and new.estado = 'resuelto')
        )
      then
        raise exception 'Transición de estado no permitida para técnico: % -> %', old.estado, new.estado
          using errcode = 'P0001';
      end if;

    elsif v_rol is distinct from 'admin' then
      -- Empleados e inactivos no actualizan tickets (RLS ya lo impide; esto es una segunda barrera).
      raise exception 'Rol no autorizado para actualizar tickets' using errcode = 'P0001';
    end if;

    -- El autor real siempre es quien hace la petición, no lo que mande el cliente.
    new.actualizado_por := auth.uid();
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

create trigger trg_validar_cambio_ticket
before update on public.tickets
for each row
execute function public.validar_cambio_ticket();

-- Registra en ticket_eventos la creación y cada cambio de estado.
-- Regla RNF-AUD-01: todo cambio de estado queda con autor y fecha.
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
  elsif new.estado is distinct from old.estado then
    insert into public.ticket_eventos (ticket_id, autor_id, estado_anterior, estado_nuevo, nota)
    values (new.id, coalesce(auth.uid(), new.actualizado_por), old.estado, new.estado, 'Cambio de estado');
  end if;
  return new;
end;
$$;

create trigger trg_registrar_evento_ticket
after insert or update of estado on public.tickets
for each row
execute function public.registrar_evento_ticket();

-- ---------- Permisos ----------
-- anon (sin sesión) no toca ninguna tabla. La seguridad fina la da RLS (0002_rls.sql).
revoke all on all tables in schema public from anon;
grant select, insert, update, delete on all tables in schema public to authenticated;

-- Las funciones de trigger no se llaman directo; mi_rol solo la usan usuarios con sesión.
revoke execute on function public.mi_rol()                  from public, anon;
revoke execute on function public.preparar_ticket_nuevo()   from public, anon, authenticated;
revoke execute on function public.validar_cambio_ticket()   from public, anon, authenticated;
revoke execute on function public.registrar_evento_ticket() from public, anon, authenticated;
grant  execute on function public.mi_rol() to authenticated;

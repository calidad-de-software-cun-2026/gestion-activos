-- seed.sql
-- Capa: base de datos. Inserta datos de prueba. No crea usuarios: deben existir en auth.users.
-- Ejecutar después de 0001, 0002 y 0003, y después de crear usuarios de prueba.

-- Perfiles de prueba (ids desde auth.users por correo)
insert into public.perfiles (id, nombre, rol, activo)
select u.id, 'Ana Admin', 'admin'::public.rol_usuario, true
from auth.users u where u.email = 'admin@prueba.local'
on conflict (id) do update set nombre = excluded.nombre, rol = excluded.rol, activo = excluded.activo;

insert into public.perfiles (id, nombre, rol, activo)
select u.id, 'Tomás Técnico', 'tecnico'::public.rol_usuario, true
from auth.users u where u.email = 'tecnico@prueba.local'
on conflict (id) do update set nombre = excluded.nombre, rol = excluded.rol, activo = excluded.activo;

insert into public.perfiles (id, nombre, rol, activo)
select u.id, 'Teresa Técnica', 'tecnico'::public.rol_usuario, true
from auth.users u where u.email = 'tecnico2@prueba.local'
on conflict (id) do update set nombre = excluded.nombre, rol = excluded.rol, activo = excluded.activo;

insert into public.perfiles (id, nombre, rol, activo)
select u.id, 'Elena Empleada', 'empleado'::public.rol_usuario, true
from auth.users u where u.email = 'empleado@prueba.local'
on conflict (id) do update set nombre = excluded.nombre, rol = excluded.rol, activo = excluded.activo;

-- Equipos de prueba
insert into public.equipos (id, codigo, tipo, marca, modelo, serial, ubicacion, estado, asignado_a)
values
  ('10000000-0000-0000-0000-000000000001', 'EQ-0001', 'Laptop', 'Dell', 'Latitude 5420', 'DL5420-001', 'Oficina 201', 'asignado', (select id from auth.users where email = 'empleado@prueba.local')),
  ('10000000-0000-0000-0000-000000000002', 'EQ-0002', 'Monitor', 'LG', '24MK600', 'LG24-002', 'Oficina 201', 'asignado', (select id from auth.users where email = 'empleado@prueba.local')),
  ('10000000-0000-0000-0000-000000000003', 'EQ-0003', 'Teclado', 'Logitech', 'K380', 'LK380-003', 'Oficina 201', 'asignado', (select id from auth.users where email = 'empleado@prueba.local')),
  ('10000000-0000-0000-0000-000000000004', 'EQ-0004', 'Laptop', 'Lenovo', 'ThinkPad T14', 'LT14-004', 'Bodega TI', 'en_mantenimiento', null),
  ('10000000-0000-0000-0000-000000000005', 'EQ-0005', 'Impresora', 'HP', 'LaserJet M404', 'HP404-005', 'Bodega TI', 'dado_de_baja', null),
  ('10000000-0000-0000-0000-000000000006', 'EQ-0006', 'Mouse', 'Logitech', 'M185', 'LM185-006', 'Bodega TI', 'disponible', null),
  ('10000000-0000-0000-0000-000000000007', 'EQ-0007', 'Tablet', 'Samsung', 'Galaxy Tab A8', 'SGT8-007', 'Bodega TI', 'disponible', null),
  ('10000000-0000-0000-0000-000000000008', 'EQ-0008', 'Proyector', 'Epson', 'X49', 'EPX49-008', 'Sala de juntas', 'disponible', null)
on conflict (id) do update set
  codigo = excluded.codigo,
  tipo = excluded.tipo,
  marca = excluded.marca,
  modelo = excluded.modelo,
  serial = excluded.serial,
  ubicacion = excluded.ubicacion,
  estado = excluded.estado,
  asignado_a = excluded.asignado_a;

-- Tickets de prueba (uno por cada estado)
insert into public.tickets (id, equipo_id, creado_por, tecnico_id, actualizado_por, descripcion, prioridad, estado, diagnostico, solucion, creado_en, actualizado_en, cerrado_en)
values
  (
    '20000000-0000-0000-0000-000000000001',
    '10000000-0000-0000-0000-000000000001',
    (select id from auth.users where email = 'empleado@prueba.local'),
    null,
    (select id from auth.users where email = 'empleado@prueba.local'),
    'La laptop no enciende después de actualización.',
    'alta',
    'abierto',
    null,
    null,
    now() - interval '4 days',
    now() - interval '4 days',
    null
  ),
  (
    '20000000-0000-0000-0000-000000000002',
    '10000000-0000-0000-0000-000000000002',
    (select id from auth.users where email = 'empleado@prueba.local'),
    (select id from auth.users where email = 'tecnico@prueba.local'),
    (select id from auth.users where email = 'admin@prueba.local'),
    'El monitor parpadea intermitentemente.',
    'media',
    'asignado',
    null,
    null,
    now() - interval '3 days',
    now() - interval '2 days',
    null
  ),
  (
    '20000000-0000-0000-0000-000000000003',
    '10000000-0000-0000-0000-000000000003',
    (select id from auth.users where email = 'empleado@prueba.local'),
    (select id from auth.users where email = 'tecnico@prueba.local'),
    (select id from auth.users where email = 'tecnico@prueba.local'),
    'El teclado tiene teclas que no responden.',
    'media',
    'en_proceso',
    'Membrana del teclado con residuos de líquido.',
    null,
    now() - interval '2 days',
    now() - interval '1 day',
    null
  ),
  (
    '20000000-0000-0000-0000-000000000004',
    '10000000-0000-0000-0000-000000000006',
    (select id from auth.users where email = 'empleado@prueba.local'),
    (select id from auth.users where email = 'tecnico2@prueba.local'),
    (select id from auth.users where email = 'tecnico2@prueba.local'),
    'El mouse inalámbrico se desconecta.',
    'baja',
    'resuelto',
    'Receptor USB defectuoso.',
    'Se reemplazó el receptor y se emparejó de nuevo.',
    now() - interval '5 days',
    now() - interval '1 day',
    null
  )
on conflict (id) do update set
  equipo_id = excluded.equipo_id,
  creado_por = excluded.creado_por,
  tecnico_id = excluded.tecnico_id,
  actualizado_por = excluded.actualizado_por,
  descripcion = excluded.descripcion,
  prioridad = excluded.prioridad,
  estado = excluded.estado,
  diagnostico = excluded.diagnostico,
  solucion = excluded.solucion;

-- Mantenimientos de prueba
insert into public.mantenimientos (id, equipo_id, tecnico_id, tipo, observaciones, fecha)
values
  (
    '30000000-0000-0000-0000-000000000001',
    '10000000-0000-0000-0000-000000000004',
    (select id from auth.users where email = 'tecnico@prueba.local'),
    'preventivo',
    'Limpieza interna y cambio de pasta térmica.',
    current_date - 10
  ),
  (
    '30000000-0000-0000-0000-000000000002',
    '10000000-0000-0000-0000-000000000005',
    (select id from auth.users where email = 'tecnico2@prueba.local'),
    'correctivo',
    'Diagnóstico de falla de fusor; equipo dado de baja.',
    current_date - 20
  )
on conflict (id) do update set
  equipo_id = excluded.equipo_id,
  tecnico_id = excluded.tecnico_id,
  tipo = excluded.tipo,
  observaciones = excluded.observaciones,
  fecha = excluded.fecha;

-- Ajusta el contador de códigos para que el próximo equipo nuevo sea EQ-0009 (ver 0004).
select setval(
  'public.equipos_codigo_seq',
  greatest(coalesce((select max(substring(codigo from '^EQ-(\d+)$')::int) from public.equipos), 0), 1),
  exists (select 1 from public.equipos)
);

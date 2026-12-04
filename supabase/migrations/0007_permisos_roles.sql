-- 0007_permisos_roles.sql
-- Capa: base de datos. Permisos explícitos por rol sobre las tablas de public.
-- Los proyectos nuevos de Supabase ya no dan permisos automáticos sobre las tablas que
-- crea postgres: service_role (el backend) quedaba sin poder leer ni escribir
-- ("permission denied for table perfiles"). Cada migración que cree una tabla debe
-- repetir estos grants.

-- Backend (llave secreta): ignora RLS, pero igual necesita privilegios de tabla.
grant select, insert, update, delete on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;

-- truncate, references y trigger no los usa la API y truncate se salta RLS:
-- solo los conserva postgres.
revoke truncate, references, trigger on all tables in schema public from authenticated, service_role;

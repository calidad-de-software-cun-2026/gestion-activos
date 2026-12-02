-- 0003_storage.sql
-- Crea el bucket privado para fotos de tickets y sus políticas de Storage.
-- Regla RNF-SEG-03: bucket de fotos privado con políticas de acceso por ticket.

-- Crear bucket privado para fotos de tickets.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'fotos-tickets',
  'fotos-tickets',
  false,
  5242880,
  array['image/jpeg', 'image/png']
)
on conflict (id) do nothing;

-- Storage: el técnico asignado al ticket puede subir fotos a la carpeta del ticket.
create policy storage_fotos_insert_tecnico_asignado
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'fotos-tickets'
  and (storage.foldername(name))[1] = 'tickets'
  and exists (
    select 1
    from public.tickets t
    where t.id::text = (storage.foldername(name))[2]
      and t.tecnico_id = auth.uid()
      and public.mi_rol() = 'tecnico'
  )
);

-- Storage: quien puede ver el ticket puede ver sus fotos.
create policy storage_fotos_select_visibles_por_ticket
on storage.objects
for select
to authenticated
using (
  bucket_id = 'fotos-tickets'
  and exists (
    select 1
    from public.tickets t
    where t.id::text = (storage.foldername(name))[2]
  )
);

-- Storage: solo admin puede eliminar fotos del bucket.
create policy storage_fotos_delete_admin
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'fotos-tickets'
  and public.mi_rol() = 'admin'
);

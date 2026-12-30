-- 0022_rls_eventos_y_storage_fotos.sql
-- Capa: base de datos. Corrige dos políticas RLS que no verificaban visibilidad real.
--
-- C-2: La política SELECT de storage.objects para fotos-tickets solo verificaba que
--      existiera el ticket, no que el usuario pudiera verlo. Cualquier usuario
--      autenticado podía descargar fotos de tickets ajenos si conocía el UUID.
--
-- M-6: La política SELECT de ticket_eventos tampoco aplicaba las mismas restricciones
--      que la RLS de tickets. Un empleado con el UUID de un ticket ajeno podía leer
--      su historial completo de eventos.
--
-- Ambas políticas ahora replican la misma lógica de visibilidad de tickets:
--   - admin: ve todo
--   - técnico: ve todo (necesita el historial completo para trabajar)
--   - empleado: solo sus tickets (creado_por = auth.uid())
--   - usuario inactivo (mi_rol() IS NULL): no ve nada

-- =====================
-- M-6: ticket_eventos
-- =====================

drop policy if exists ticket_eventos_select_visibles_por_ticket on public.ticket_eventos;

create policy ticket_eventos_select_visibles_por_ticket
on public.ticket_eventos
for select
to authenticated
using (
  public.mi_rol() is not null
  and exists (
    select 1
    from public.tickets t
    where t.id = ticket_id
      and (
        public.mi_rol() in ('admin', 'tecnico')
        or t.creado_por = auth.uid()
        or t.tecnico_id = auth.uid()
      )
  )
);

-- =====================
-- C-2: storage.objects (fotos-tickets)
-- =====================

drop policy if exists storage_fotos_select_visibles_por_ticket on storage.objects;

create policy storage_fotos_select_visibles_por_ticket
on storage.objects
for select
to authenticated
using (
  bucket_id = 'fotos-tickets'
  and public.mi_rol() is not null
  and exists (
    select 1
    from public.tickets t
    where t.id::text = (storage.foldername(name))[2]
      and (
        public.mi_rol() in ('admin', 'tecnico')
        or t.creado_por = auth.uid()
        or t.tecnico_id = auth.uid()
      )
  )
);

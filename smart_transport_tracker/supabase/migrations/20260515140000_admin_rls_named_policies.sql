-- Phase 6: named admin RLS policies (idempotent with schema / prior migrations).

drop policy if exists "Admin can select all tickets" on public.tickets;
create policy "Admin can select all tickets"
on public.tickets for select
to authenticated
using (
  exists (
    select 1 from public.users
    where id = auth.uid() and role = 'admin'
  )
);

drop policy if exists "Admin can select all users" on public.users;
create policy "Admin can select all users"
on public.users for select
to authenticated
using (
  auth.uid() = id
  or exists (
    select 1 from public.users
    where id = auth.uid() and role = 'admin'
  )
);

drop policy if exists "Admin can update alerts" on public.alerts;
create policy "Admin can update alerts"
on public.alerts for update
to authenticated
using (
  exists (
    select 1 from public.users
    where id = auth.uid() and role = 'admin'
  )
)
with check (
  exists (
    select 1 from public.users
    where id = auth.uid() and role = 'admin'
  )
);

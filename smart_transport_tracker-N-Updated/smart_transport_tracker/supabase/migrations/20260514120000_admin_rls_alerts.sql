-- Admin dashboard: alert moderation columns, admin RLS for tickets/users/alerts,
-- and realtime on tickets for operator refresh.

alter table public.alerts
  add column if not exists acknowledged_at timestamptz,
  add column if not exists flagged boolean not null default false;

-- Admin may read all tickets (RLS policies are OR-combined for SELECT).
drop policy if exists "tickets_admin_select" on public.tickets;
create policy "tickets_admin_select" on public.tickets
  for select using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.role = 'admin'
    )
  );

-- Admin profiles for ticket analytics (e.g. loyalty totals).
drop policy if exists "users_admin_select" on public.users;
create policy "users_admin_select" on public.users
  for select using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.role = 'admin'
    )
  );

-- Admins can acknowledge / flag transport alerts.
drop policy if exists "alerts_admin_update" on public.alerts;
create policy "alerts_admin_update" on public.alerts
  for update using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.role = 'admin'
    )
  )
  with check (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.role = 'admin'
    )
  );

-- Near-real-time ticket board in the admin app.
DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.tickets;
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

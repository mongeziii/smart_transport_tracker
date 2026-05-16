-- =============================================================
-- Smart Public Transport Tracker — Supabase schema
-- =============================================================
-- Run this entire file in the Supabase SQL editor (or via psql).
-- It creates all tables, indexes, foreign keys, RLS policies and
-- enables realtime on the tables the app subscribes to.
-- =============================================================

-- Useful extensions
create extension if not exists "uuid-ossp";
create extension if not exists "pgcrypto";

-- =============================================================
-- 1. Profiles (mirrors auth.users)
-- =============================================================
create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text,
  phone_number text,
  avatar_url text,
  preferred_language text default 'en',
  loyalty_points integer not null default 0,
  role text not null default 'user',
  created_at timestamptz not null default now()
);

create index if not exists users_email_idx on public.users (email);

alter table public.users add column if not exists role text not null default 'user';

-- Auto-create a profile row when auth.users gets a new row.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.users (id, email, full_name, phone_number)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.raw_user_meta_data ->> 'phone_number'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =============================================================
-- 2. Routes & Stops
-- =============================================================
create table if not exists public.routes (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  origin text not null,
  destination text not null,
  transport_type text not null default 'taxi'
    check (transport_type in ('taxi','minibus','bus','rapid')),
  distance_km numeric(8,2) not null default 0,
  estimated_minutes integer not null default 0,
  fare numeric(10,2),
  polyline jsonb default '[]'::jsonb,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.stops (
  id uuid primary key default uuid_generate_v4(),
  stop_name text not null,
  latitude double precision not null,
  longitude double precision not null,
  address text,
  route_ids text[] default array[]::text[],
  created_at timestamptz not null default now()
);

create index if not exists stops_route_ids_idx on public.stops using gin (route_ids);

-- =============================================================
-- 3. Vehicles & live locations
-- =============================================================
create table if not exists public.vehicles (
  id uuid primary key default uuid_generate_v4(),
  plate_number text not null unique,
  transport_type text not null
    check (transport_type in ('taxi','minibus','bus','rapid')),
  driver_name text not null default 'Unknown',
  occupancy text not null default 'low'
    check (occupancy in ('low','medium','high')),
  speed numeric(5,2) not null default 0,
  status text not null default 'active'
    check (status in ('active','idle','offline')),
  route_id uuid references public.routes(id) on delete set null,
  route_name text,
  latitude double precision not null default 0,
  longitude double precision not null default 0,
  heading numeric(6,2) not null default 0,
  route_progress numeric(8,6) not null default 0
    check (route_progress >= 0 and route_progress <= 1),
  simulation_enabled boolean not null default true,
  updated_at timestamptz not null default now()
);

create index if not exists vehicles_route_id_idx on public.vehicles (route_id);
create index if not exists vehicles_status_idx on public.vehicles (status);

create table if not exists public.vehicle_locations (
  id bigserial primary key,
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  latitude double precision not null,
  longitude double precision not null,
  heading numeric(6,2) default 0,
  speed numeric(5,2) default 0,
  updated_at timestamptz not null default now()
);

create index if not exists vehicle_locations_vid_time_idx
  on public.vehicle_locations (vehicle_id, updated_at desc);

-- =============================================================
-- 4. Alerts
-- =============================================================
create table if not exists public.alerts (
  id uuid primary key default uuid_generate_v4(),
  title text not null,
  message text not null,
  severity text not null default 'info'
    check (severity in ('info','warning','danger')),
  route_id uuid references public.routes(id) on delete cascade,
  created_at timestamptz not null default now(),
  acknowledged_at timestamptz,
  flagged boolean not null default false
);

create index if not exists alerts_created_at_idx
  on public.alerts (created_at desc);

-- =============================================================
-- 5. Tickets
-- =============================================================
create table if not exists public.tickets (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references public.users(id) on delete cascade,
  route_id uuid references public.routes(id) on delete set null,
  route_name text not null,
  origin text,
  destination text,
  fare numeric(10,2) not null default 0,
  transport_type text not null default 'taxi',
  valid_until timestamptz not null,
  status text not null default 'active'
    check (status in ('active','used','expired','cancelled')),
  purchased_at timestamptz not null default now(),
  payment_method text default 'card',
  booking_reference text
);

create index if not exists tickets_user_idx on public.tickets (user_id);

-- =============================================================
-- 6. Favourite routes
-- =============================================================
create table if not exists public.favorite_routes (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references public.users(id) on delete cascade,
  origin text not null,
  destination text not null,
  label text,
  created_at timestamptz not null default now(),
  unique (user_id, origin, destination)
);

-- =============================================================
-- 7. Ratings
-- =============================================================
create table if not exists public.ratings (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references public.users(id) on delete cascade,
  vehicle_id uuid references public.vehicles(id) on delete set null,
  overall_rating numeric(2,1) not null check (overall_rating between 0 and 5),
  punctuality_rating numeric(2,1) check (punctuality_rating between 0 and 5),
  cleanliness_rating numeric(2,1) check (cleanliness_rating between 0 and 5),
  safety_rating numeric(2,1) check (safety_rating between 0 and 5),
  driver_behavior_rating numeric(2,1) check (driver_behavior_rating between 0 and 5),
  review_text text,
  created_at timestamptz not null default now()
);

create index if not exists ratings_vehicle_idx on public.ratings (vehicle_id);

-- =============================================================
-- 8. Row-Level Security
-- =============================================================
alter table public.users enable row level security;
alter table public.routes enable row level security;
alter table public.stops enable row level security;
alter table public.vehicles enable row level security;
alter table public.vehicle_locations enable row level security;
alter table public.alerts enable row level security;
alter table public.tickets enable row level security;
alter table public.favorite_routes enable row level security;
alter table public.ratings enable row level security;

-- Users can read & update only their own profile
drop policy if exists "users_self_read" on public.users;
create policy "users_self_read" on public.users
  for select using (auth.uid() = id);

drop policy if exists "users_self_upsert" on public.users;
create policy "users_self_upsert" on public.users
  for insert with check (auth.uid() = id);

drop policy if exists "users_self_update" on public.users;
create policy "users_self_update" on public.users
  for update using (auth.uid() = id);

-- Public read for routes, stops, vehicles, alerts (the app shows these to everyone)
drop policy if exists "public_read_routes" on public.routes;
create policy "public_read_routes" on public.routes for select using (true);

drop policy if exists "public_read_stops" on public.stops;
create policy "public_read_stops" on public.stops for select using (true);

drop policy if exists "public_read_vehicles" on public.vehicles;
create policy "public_read_vehicles" on public.vehicles for select using (true);

drop policy if exists "public_read_vehicle_locations" on public.vehicle_locations;
create policy "public_read_vehicle_locations" on public.vehicle_locations for select using (true);

drop policy if exists "public_read_alerts" on public.alerts;
create policy "public_read_alerts" on public.alerts for select using (true);

-- Tickets, favorites, ratings — owner-only
drop policy if exists "tickets_owner_all" on public.tickets;
create policy "tickets_owner_all" on public.tickets
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "favorites_owner_all" on public.favorite_routes;
create policy "favorites_owner_all" on public.favorite_routes
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "ratings_owner_write" on public.ratings;
create policy "ratings_owner_write" on public.ratings
  for insert with check (auth.uid() = user_id);

drop policy if exists "ratings_public_read" on public.ratings;
create policy "ratings_public_read" on public.ratings for select using (true);

-- Admin dashboard (see migrations/20260514120000_admin_rls_alerts.sql)
drop policy if exists "tickets_admin_select" on public.tickets;
create policy "tickets_admin_select" on public.tickets
  for select using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.role = 'admin'
    )
  );

drop policy if exists "users_admin_select" on public.users;
create policy "users_admin_select" on public.users
  for select using (
    exists (
      select 1 from public.users u
      where u.id = auth.uid() and u.role = 'admin'
    )
  );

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

-- =============================================================
-- 9. Realtime: enable on the tables the app subscribes to
-- =============================================================
alter publication supabase_realtime add table public.vehicles;
alter publication supabase_realtime add table public.vehicle_locations;
alter publication supabase_realtime add table public.alerts;
alter publication supabase_realtime add table public.tickets;

-- =============================================================
-- 11. Tickets: payment fields (replaces QR column on existing DBs)
--     Mirror of supabase/migrations/20260513120000_tickets_payment_fields.sql
--     for manual SQL editor runs. Prefer `supabase db push` / migrations in CI.
-- =============================================================
alter table public.tickets add column if not exists payment_method text default 'card';
alter table public.tickets add column if not exists booking_reference text;

update public.tickets
set booking_reference = upper(substring(replace(id::text, '-', '') from 1 for 8))
where coalesce(trim(booking_reference), '') = '';

alter table public.tickets drop column if exists qr_code;

-- =============================================================
-- 12. Seed demo data (Durban-centric)
-- =============================================================
insert into public.routes (id, name, origin, destination, transport_type, distance_km, estimated_minutes, fare, polyline)
values
  ('00000000-0000-0000-0000-000000000001', 'CBD ↔ uShaka', 'Durban Station', 'uShaka Marine', 'minibus', 3.2, 14, 14.00,
   '[{"lat":-29.8579,"lng":31.0292},{"lat":-29.8624,"lng":31.0360},{"lat":-29.8676,"lng":31.0440}]'::jsonb),
  ('00000000-0000-0000-0000-000000000002', 'CBD ↔ Gateway', 'Durban Station', 'Gateway Mall',  'bus', 18.5, 35, 28.00,
   '[{"lat":-29.8579,"lng":31.0292},{"lat":-29.8000,"lng":31.0500},{"lat":-29.7600,"lng":31.0600},{"lat":-29.7257,"lng":31.0697}]'::jsonb),
  ('00000000-0000-0000-0000-000000000003', 'UKZN ↔ Berea',  'UKZN Howard College', 'Berea Centre', 'taxi', 4.6, 18, 16.00,
   '[{"lat":-29.8662,"lng":30.9777},{"lat":-29.8550,"lng":30.9900},{"lat":-29.8466,"lng":31.0019}]'::jsonb),
  ('00000000-0000-0000-0000-000000000004', 'Pavilion ↔ CBD','Pavilion Mall', 'Workshop Mall', 'rapid', 12.4, 24, 22.00,
   '[{"lat":-29.8194,"lng":30.9252},{"lat":-29.8400,"lng":30.9700},{"lat":-29.8556,"lng":31.0214}]'::jsonb)
on conflict (id) do nothing;

-- Full simulation (functions, fleet seed, pg_cron):
-- supabase/migrations/20260515160000_vehicle_simulation.sql

insert into public.stops (stop_name, latitude, longitude, address) values
  ('Durban Station', -29.8579, 31.0292, 'NMR Avenue, Durban'),
  ('uShaka Marine', -29.8676, 31.0440, '1 King Shaka Ave'),
  ('Gateway Mall', -29.7257, 31.0697, '1 Palm Boulevard, Umhlanga'),
  ('UKZN Howard College', -29.8662, 30.9777, 'King George V Ave'),
  ('Pavilion Mall', -29.8194, 30.9252, 'Jack Martens Drive'),
  ('Workshop Mall', -29.8556, 31.0214, '99 Samora Machel St')
on conflict do nothing;

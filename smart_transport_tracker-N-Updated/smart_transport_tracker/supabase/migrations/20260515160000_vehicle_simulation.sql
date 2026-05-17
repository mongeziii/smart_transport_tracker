-- Vehicle path simulation: route polylines, progress column, seed fleet,
-- server-side tick (for pg_cron), and realtime-friendly vehicle updates.
-- Run in Supabase SQL Editor or: supabase db push

-- ---------------------------------------------------------------------------
-- 1. Vehicle simulation columns
-- ---------------------------------------------------------------------------
alter table public.vehicles
  add column if not exists route_progress numeric(8, 6) not null default 0
    check (route_progress >= 0 and route_progress <= 1);

alter table public.vehicles
  add column if not exists simulation_enabled boolean not null default true;

comment on column public.vehicles.route_progress is
  'Normalized position along routes.polyline (0 = start, 1 = end).';

comment on column public.vehicles.simulation_enabled is
  'When true, simulate_vehicle_positions() advances this vehicle on its route.';

-- ---------------------------------------------------------------------------
-- 2. Geographic helpers (haversine + polyline sampling)
-- ---------------------------------------------------------------------------
create or replace function public.haversine_m(
  lat1 double precision,
  lon1 double precision,
  lat2 double precision,
  lon2 double precision
) returns double precision
language sql
immutable
as $$
  select 6371000.0 * 2.0 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2.0), 2.0) +
    cos(radians(lat1)) * cos(radians(lat2)) *
    power(sin(radians(lon2 - lon1) / 2.0), 2.0)
  ));
$$;

create or replace function public.polyline_length_m(polyline jsonb)
returns double precision
language plpgsql
immutable
as $$
declare
  n integer;
  i integer;
  total double precision := 0;
  lat1 double precision;
  lon1 double precision;
  lat2 double precision;
  lon2 double precision;
begin
  n := coalesce(jsonb_array_length(polyline), 0);
  if n < 2 then
    return 0;
  end if;
  for i in 0..(n - 2) loop
    lat1 := (polyline -> i ->> 'lat')::double precision;
    lon1 := (polyline -> i ->> 'lng')::double precision;
    lat2 := (polyline -> (i + 1) ->> 'lat')::double precision;
    lon2 := (polyline -> (i + 1) ->> 'lng')::double precision;
    total := total + public.haversine_m(lat1, lon1, lat2, lon2);
  end loop;
  return total;
end;
$$;

create or replace function public.point_at_progress(
  polyline jsonb,
  t numeric
) returns table(lat double precision, lng double precision)
language plpgsql
immutable
as $$
declare
  n integer;
  total double precision;
  target double precision;
  walked double precision := 0;
  seg double precision;
  seg_t numeric;
  i integer;
  lat1 double precision;
  lon1 double precision;
  lat2 double precision;
  lon2 double precision;
begin
  n := coalesce(jsonb_array_length(polyline), 0);
  if n = 0 then
    lat := 0;
    lng := 0;
    return next;
  end if;
  if n = 1 then
    lat := (polyline -> 0 ->> 'lat')::double precision;
    lng := (polyline -> 0 ->> 'lng')::double precision;
    return next;
  end if;

  t := greatest(0, least(1, t));
  if t <= 0 then
    lat := (polyline -> 0 ->> 'lat')::double precision;
    lng := (polyline -> 0 ->> 'lng')::double precision;
    return next;
  end if;
  if t >= 1 then
    lat := (polyline -> (n - 1) ->> 'lat')::double precision;
    lng := (polyline -> (n - 1) ->> 'lng')::double precision;
    return next;
  end if;

  total := public.polyline_length_m(polyline);
  if total <= 0 then
    lat := (polyline -> 0 ->> 'lat')::double precision;
    lng := (polyline -> 0 ->> 'lng')::double precision;
    return next;
  end if;

  target := total * t;
  for i in 0..(n - 2) loop
    lat1 := (polyline -> i ->> 'lat')::double precision;
    lon1 := (polyline -> i ->> 'lng')::double precision;
    lat2 := (polyline -> (i + 1) ->> 'lat')::double precision;
    lon2 := (polyline -> (i + 1) ->> 'lng')::double precision;
    seg := public.haversine_m(lat1, lon1, lat2, lon2);
    if walked + seg >= target then
      seg_t := case when seg > 0 then (target - walked) / seg else 0 end;
      lat := lat1 + (lat2 - lat1) * seg_t;
      lng := lon1 + (lon2 - lon1) * seg_t;
      return next;
    end if;
    walked := walked + seg;
  end loop;

  lat := (polyline -> (n - 1) ->> 'lat')::double precision;
  lng := (polyline -> (n - 1) ->> 'lng')::double precision;
  return next;
end;
$$;

create or replace function public.bearing_at_progress(
  polyline jsonb,
  t numeric
) returns numeric
language plpgsql
immutable
as $$
declare
  eps constant numeric := 0.002;
  p1 record;
  p2 record;
  dlon double precision;
  y double precision;
  x double precision;
begin
  select * into p1 from public.point_at_progress(polyline, t);
  select * into p2 from public.point_at_progress(polyline, least(1, t + eps));
  dlon := radians(p2.lng - p1.lng);
  y := sin(dlon) * cos(radians(p2.lat));
  x := cos(radians(p1.lat)) * sin(radians(p2.lat))
    - sin(radians(p1.lat)) * cos(radians(p2.lat)) * cos(dlon);
  return (degrees(atan2(y, x)) + 360.0)::numeric % 360.0;
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Advance all simulated vehicles (call from pg_cron or SQL editor)
-- ---------------------------------------------------------------------------
create or replace function public.simulate_vehicle_positions(
  tick_seconds numeric default 1.0
) returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  rec record;
  path_len double precision;
  speed_ms double precision;
  delta numeric;
  new_progress numeric;
  pos record;
  updated_count integer := 0;
begin
  for rec in
    select
      v.id,
      v.speed,
      v.route_progress,
      r.polyline
    from public.vehicles v
    inner join public.routes r on r.id = v.route_id
    where v.status = 'active'
      and v.simulation_enabled = true
      and coalesce(jsonb_array_length(r.polyline), 0) >= 2
  loop
    path_len := public.polyline_length_m(rec.polyline);
    if path_len <= 0 then
      continue;
    end if;

    speed_ms := greatest(coalesce(rec.speed, 40), 5) / 3.6;
    delta := (speed_ms * tick_seconds) / path_len;
    new_progress := (rec.route_progress + delta) % 1.0;

    select * into pos from public.point_at_progress(rec.polyline, new_progress);

    update public.vehicles
    set
      latitude = pos.lat,
      longitude = pos.lng,
      heading = public.bearing_at_progress(rec.polyline, new_progress),
      route_progress = new_progress,
      updated_at = now()
    where id = rec.id;

    insert into public.vehicle_locations (
      vehicle_id, latitude, longitude, heading, speed, updated_at
    ) values (
      rec.id,
      pos.lat,
      pos.lng,
      public.bearing_at_progress(rec.polyline, new_progress),
      greatest(coalesce(rec.speed, 40), 5),
      now()
    );

    updated_count := updated_count + 1;
  end loop;

  return updated_count;
end;
$$;

revoke all on function public.simulate_vehicle_positions(numeric) from public;
grant execute on function public.simulate_vehicle_positions(numeric) to service_role;
grant execute on function public.simulate_vehicle_positions(numeric) to postgres;

-- Authenticated users can invoke once for testing (optional).
grant execute on function public.simulate_vehicle_positions(numeric) to authenticated;

-- ---------------------------------------------------------------------------
-- 4. Route polylines (Durban demo paths — matches Flutter demo_data_service)
-- ---------------------------------------------------------------------------
update public.routes set polyline = '[
  {"lat": -29.8579, "lng": 31.0292},
  {"lat": -29.8624, "lng": 31.0360},
  {"lat": -29.8676, "lng": 31.0440}
]'::jsonb
where id = '00000000-0000-0000-0000-000000000001'::uuid;

update public.routes set polyline = '[
  {"lat": -29.8579, "lng": 31.0292},
  {"lat": -29.8000, "lng": 31.0500},
  {"lat": -29.7600, "lng": 31.0600},
  {"lat": -29.7257, "lng": 31.0697}
]'::jsonb
where id = '00000000-0000-0000-0000-000000000002'::uuid;

update public.routes set polyline = '[
  {"lat": -29.8662, "lng": 30.9777},
  {"lat": -29.8550, "lng": 30.9900},
  {"lat": -29.8466, "lng": 31.0019}
]'::jsonb
where id = '00000000-0000-0000-0000-000000000003'::uuid;

update public.routes set polyline = '[
  {"lat": -29.8194, "lng": 30.9252},
  {"lat": -29.8400, "lng": 30.9700},
  {"lat": -29.8556, "lng": 31.0214}
]'::jsonb
where id = '00000000-0000-0000-0000-000000000004'::uuid;

-- ---------------------------------------------------------------------------
-- 5. Seed fleet linked to routes
-- ---------------------------------------------------------------------------
insert into public.vehicles (
  id, plate_number, transport_type, driver_name, occupancy, speed, status,
  route_id, route_name, latitude, longitude, heading, route_progress,
  simulation_enabled, updated_at
) values
  (
    '00000000-0000-0000-0000-000000000101',
    'ND 123 GP', 'minibus', 'Sipho M.', 'medium', 38, 'active',
    '00000000-0000-0000-0000-000000000001', 'CBD ↔ uShaka',
    -29.8624, 31.0360, 120, 0.35, true, now()
  ),
  (
    '00000000-0000-0000-0000-000000000102',
    'ND 987 KZ', 'bus', 'Thandi N.', 'high', 52, 'active',
    '00000000-0000-0000-0000-000000000002', 'CBD ↔ Gateway',
    -29.7900, 31.0520, 25, 0.42, true, now()
  ),
  (
    '00000000-0000-0000-0000-000000000103',
    'ND 444 ZN', 'taxi', 'Mandla P.', 'low', 28, 'active',
    '00000000-0000-0000-0000-000000000003', 'UKZN ↔ Berea',
    -29.8550, 30.9900, 60, 0.50, true, now()
  ),
  (
    '00000000-0000-0000-0000-000000000104',
    'ND 555 PV', 'rapid', 'Ayanda K.', 'medium', 64, 'active',
    '00000000-0000-0000-0000-000000000004', 'Pavilion ↔ CBD',
    -29.8400, 30.9700, 110, 0.33, true, now()
  ),
  (
    '00000000-0000-0000-0000-000000000105',
    'ND 222 TX', 'taxi', 'Bongani Z.', 'low', 0, 'idle',
    '00000000-0000-0000-0000-000000000001', 'CBD ↔ uShaka',
    -29.8579, 31.0292, 0, 0, false, now()
  )
on conflict (id) do update set
  route_id = excluded.route_id,
  route_name = excluded.route_name,
  latitude = excluded.latitude,
  longitude = excluded.longitude,
  heading = excluded.heading,
  route_progress = excluded.route_progress,
  simulation_enabled = excluded.simulation_enabled,
  speed = excluded.speed,
  status = excluded.status,
  updated_at = excluded.updated_at;

-- ---------------------------------------------------------------------------
-- 6. pg_cron: tick every 5 seconds (enable pg_cron under Database → Extensions)
-- ---------------------------------------------------------------------------
create extension if not exists pg_cron with schema extensions;

do $cron$
declare
  job_id bigint;
begin
  if exists (
    select 1 from pg_namespace where nspname = 'cron'
  ) then
    if exists (select 1 from cron.job where jobname = 'vehicle-simulation-tick') then
      select jobid into job_id from cron.job
      where jobname = 'vehicle-simulation-tick' limit 1;
      perform cron.unschedule(job_id);
    end if;
    perform cron.schedule(
      'vehicle-simulation-tick',
      '5 seconds',
      $$select public.simulate_vehicle_positions(5);$$
    );
  else
    raise notice 'pg_cron schema missing — enable pg_cron under Database → Extensions, then re-run the schedule block.';
  end if;
exception
  when others then
    raise notice 'pg_cron schedule skipped: %. Run: select public.simulate_vehicle_positions(1);', sqlerrm;
end;
$cron$;

-- Prime positions once after migration
select public.simulate_vehicle_positions(1);

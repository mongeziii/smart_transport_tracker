-- =============================================================
-- AACI (Adaptive Autonomous Commute Intelligence) Schema
-- Append to your existing Supabase schema or run in the SQL editor.
-- =============================================================

-- 1. Commute Sessions
-- Stores individual trip records per user.
-- Raw GPS coordinates are intentionally excluded (privacy by design).
-- =============================================================
create table if not exists public.commute_sessions (
  id                        uuid primary key default uuid_generate_v4(),
  user_id                   uuid not null references public.users(id) on delete cascade,
  route_id                  uuid references public.routes(id) on delete set null,
  started_at                timestamptz not null,
  ended_at                  timestamptz,
  origin                    text not null,
  destination               text not null,
  transport_type            text,
  actual_duration_minutes   integer,
  expected_duration_minutes integer,
  delay_minutes             integer,    -- actual - expected; negative = arrived early
  weather_condition         text,
  occupancy_at_departure    text,
  was_recommendation_followed boolean,
  user_rating               smallint check (user_rating between 1 and 5),
  created_at                timestamptz not null default now()
);

create index if not exists commute_sessions_user_idx
  on public.commute_sessions (user_id, started_at desc);

create index if not exists commute_sessions_route_idx
  on public.commute_sessions (route_id);

-- 2. Commute Patterns
-- Server-side aggregation of recurring commute habits.
-- =============================================================
create table if not exists public.commute_patterns (
  id                      uuid primary key default uuid_generate_v4(),
  user_id                 uuid not null references public.users(id) on delete cascade,
  route_id                uuid references public.routes(id) on delete set null,
  day_of_week             smallint not null check (day_of_week between 1 and 7),
  typical_hour            smallint not null check (typical_hour between 0 and 23),
  origin                  text not null,
  destination             text not null,
  session_count           integer not null default 1,
  average_delay_minutes   numeric(6,2) not null default 0,
  reliability_score       numeric(4,3) not null default 1.0
                            check (reliability_score between 0 and 1),
  last_observed_at        timestamptz not null default now(),
  updated_at              timestamptz not null default now(),
  unique (user_id, day_of_week, typical_hour, origin, destination)
);

create index if not exists commute_patterns_user_idx
  on public.commute_patterns (user_id);

-- 3. AACI Recommendations Log
-- Stores anonymised analytics data only — no location, no message text.
-- =============================================================
create table if not exists public.aaci_recommendations_log (
  id                  uuid primary key default uuid_generate_v4(),
  user_id             uuid not null references public.users(id) on delete cascade,
  recommendation_type text not null,
  confidence          numeric(4,3) not null,
  was_acted_upon      boolean,
  generated_at        timestamptz not null,
  created_at          timestamptz not null default now()
);

create index if not exists aaci_rec_log_user_idx
  on public.aaci_recommendations_log (user_id, generated_at desc);

-- =============================================================
-- Row-Level Security (RLS)
-- =============================================================

alter table public.commute_sessions         enable row level security;
alter table public.commute_patterns         enable row level security;
alter table public.aaci_recommendations_log enable row level security;

-- commute_sessions: users can only read/write their own sessions
drop policy if exists "commute_sessions_owner_all" on public.commute_sessions;
create policy "commute_sessions_owner_all" on public.commute_sessions
  for all
  using  (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- commute_patterns: users can only read/write their own patterns
drop policy if exists "commute_patterns_owner_all" on public.commute_patterns;
create policy "commute_patterns_owner_all" on public.commute_patterns
  for all
  using  (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- aaci_recommendations_log: insert-only for the authenticated user
drop policy if exists "aaci_rec_log_owner_insert" on public.aaci_recommendations_log;
create policy "aaci_rec_log_owner_insert" on public.aaci_recommendations_log
  for insert
  with check (auth.uid() = user_id);

drop policy if exists "aaci_rec_log_owner_read" on public.aaci_recommendations_log;
create policy "aaci_rec_log_owner_read" on public.aaci_recommendations_log
  for select
  using (auth.uid() = user_id);

-- =============================================================
-- Realtime: enable commute_sessions for live in-progress tracking
-- =============================================================
alter publication supabase_realtime add table public.commute_sessions;

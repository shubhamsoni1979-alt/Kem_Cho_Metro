-- M5: Ride session gate.
-- Run in Supabase SQL Editor after 20261214000100_checkins.sql.
--
-- Only the start-ride Edge Function (service role) creates sessions. The app
-- can read its own session and nothing else. No coordinates are stored.

create table if not exists public.ride_sessions (
  user_id    uuid primary key references public.profiles (id) on delete cascade,
  station    smallint not null check (station between 1 and 18),
  expires_at timestamptz not null
);

alter table public.ride_sessions enable row level security;

revoke all on public.ride_sessions from anon, authenticated;
grant select on public.ride_sessions to authenticated;

drop policy if exists "ride_sessions: read own" on public.ride_sessions;
create policy "ride_sessions: read own" on public.ride_sessions
  for select to authenticated
  using (user_id = (select auth.uid()));
-- No insert, update or delete policies: clients cannot create sessions.

-- Start attempts, for the 5-per-hour limit. Only the Edge Function uses it.
create table if not exists public.ride_starts (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);

create index if not exists ride_starts_user_time_idx
  on public.ride_starts (user_id, created_at desc);

alter table public.ride_starts enable row level security;
revoke all on public.ride_starts from anon, authenticated;
-- No policies: invisible to the app.

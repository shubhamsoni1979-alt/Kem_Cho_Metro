-- M10: Streaks, station passport and daily quests.
-- Run in Supabase SQL Editor after 20261220000100_games.sql.
--
--   * user_stats: ride streak (consecutive Asia/Kolkata days with a ride),
--     last ride date and total rides.
--   * stamps: the first time I started a ride at each station.
--   * Both are written only by record_ride(), which the start-ride Edge
--     Function calls (service role) each time it opens a session.
--   * daily_quests(): today's three quests, worked out from existing data.

create table if not exists public.user_stats (
  user_id        uuid primary key references public.profiles (id) on delete cascade,
  streak         integer not null default 0 check (streak >= 0),
  last_ride_date date,
  rides          integer not null default 0 check (rides >= 0)
);

create table if not exists public.stamps (
  user_id  uuid not null references public.profiles (id) on delete cascade,
  station  smallint not null check (station between 1 and 18),
  first_at timestamptz not null default now(),
  primary key (user_id, station)
);

alter table public.user_stats enable row level security;
alter table public.stamps enable row level security;
revoke all on public.user_stats, public.stamps from anon, authenticated;
grant select on public.user_stats, public.stamps to authenticated;

drop policy if exists "user_stats: read own" on public.user_stats;
create policy "user_stats: read own" on public.user_stats
  for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "stamps: read own" on public.stamps;
create policy "stamps: read own" on public.stamps
  for select to authenticated using (user_id = (select auth.uid()));

-- Today in Ahmedabad.
create or replace function public.ist_today()
returns date
language sql
stable
set search_path = ''
as $$
  select (now() at time zone 'Asia/Kolkata')::date;
$$;

-- Called by start-ride after it opens a session. Not callable from the app.
create or replace function public.record_ride(p_user uuid, p_station smallint)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  today date := public.ist_today();
begin
  insert into public.user_stats as s (user_id, streak, last_ride_date, rides)
  values (p_user, 1, today, 1)
  on conflict (user_id) do update set
    rides = s.rides + 1,
    streak = case
      when s.last_ride_date = today then s.streak          -- once per day
      when s.last_ride_date = today - 1 then s.streak + 1  -- next day
      else 1                                               -- missed a day
    end,
    last_ride_date = today;

  insert into public.stamps (user_id, station)
  values (p_user, p_station)
  on conflict (user_id, station) do nothing;
end;
$$;

revoke all on function public.record_ride(uuid, smallint)
  from public, anon, authenticated;
grant execute on function public.record_ride(uuid, smallint) to service_role;

-- Today's quests for me (Asia/Kolkata day).
create or replace function public.daily_quests()
returns table (said_hi boolean, played_game boolean, added_friend boolean)
language sql
stable
security definer
set search_path = ''
as $$
  with day as (
    select (public.ist_today()::timestamp at time zone 'Asia/Kolkata') as start
  )
  select
    exists (
      select 1 from public.messages m, day
      where m.user_id = auth.uid() and m.created_at >= day.start
    ),
    exists (
      select 1 from public.games g, day
      where auth.uid() in (g.x_user, g.o_user)
        and g.o_user is not null
        and g.created_at >= day.start
    ),
    exists (
      select 1 from public.friend_request_log r, day
      where r.user_id = auth.uid() and r.created_at >= day.start
    );
$$;

revoke all on function public.daily_quests() from public, anon;
grant execute on function public.daily_quests() to authenticated;

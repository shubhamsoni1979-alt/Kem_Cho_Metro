-- M4: Check-in and nearby riders.
-- Run in Supabase SQL Editor after 20261210000100 and 20261210000200.
--
-- Privacy rules (enforced here, never in the app):
--   * A check-in stores only a station number and an expiry. No coordinates.
--   * The server sets the expiry (20 minutes). The client cannot extend it.
--   * Riders' names and avatars are only visible to riders checked in at the
--     same station. Everyone else only gets counts per station.
--   * Riders in "Ride quietly" mode are counted out and never listed.

-- Ride quietly: hide me from Who's here. The toggle arrives in M11 (Settings).
alter table public.profiles
  add column if not exists ride_quietly boolean not null default false;

-- ---------------------------------------------------------------------------
-- checkins: one row per rider, replaced on every check-in.
-- ---------------------------------------------------------------------------
create table if not exists public.checkins (
  user_id    uuid primary key references public.profiles (id) on delete cascade,
  station    smallint not null check (station between 1 and 18),
  expires_at timestamptz not null default now() + interval '20 minutes'
);

create index if not exists checkins_station_expires_idx
  on public.checkins (station, expires_at);

-- The server decides the expiry, whatever the client sends.
create or replace function public.checkins_set_expiry()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.expires_at := now() + interval '20 minutes';
  return new;
end;
$$;

drop trigger if exists checkins_set_expiry on public.checkins;
create trigger checkins_set_expiry
  before insert or update on public.checkins
  for each row execute function public.checkins_set_expiry();

alter table public.checkins enable row level security;

revoke all on public.checkins from anon, authenticated;
grant select, delete on public.checkins to authenticated;
grant insert (user_id, station), update (station) on public.checkins
  to authenticated;

-- Read: only my own active check-in. Other riders come through the
-- functions below, which apply the privacy rules.
drop policy if exists "checkins: read own active" on public.checkins;
create policy "checkins: read own active" on public.checkins
  for select to authenticated
  using (user_id = (select auth.uid()) and expires_at > now());

drop policy if exists "checkins: insert own" on public.checkins;
create policy "checkins: insert own" on public.checkins
  for insert to authenticated
  with check (user_id = (select auth.uid()));

drop policy if exists "checkins: update own" on public.checkins;
create policy "checkins: update own" on public.checkins
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

drop policy if exists "checkins: delete own" on public.checkins;
create policy "checkins: delete own" on public.checkins
  for delete to authenticated
  using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- friendships: just enough for the "Add" button. M8 adds accept, decline,
-- unfriend, the daily limit and the "receive requests from" setting.
-- ---------------------------------------------------------------------------
create table if not exists public.friendships (
  id         uuid primary key default gen_random_uuid(),
  from_user  uuid not null default auth.uid()
               references public.profiles (id) on delete cascade,
  to_user    uuid not null references public.profiles (id) on delete cascade,
  status     text not null default 'pending'
               check (status in ('pending', 'accepted')),
  created_at timestamptz not null default now(),
  check (from_user <> to_user)
);

-- One row per pair, whichever direction it was sent in.
create unique index if not exists friendships_pair_idx on public.friendships (
  least(from_user, to_user), greatest(from_user, to_user)
);

alter table public.friendships enable row level security;

revoke all on public.friendships from anon, authenticated;
grant select on public.friendships to authenticated;
grant insert (to_user) on public.friendships to authenticated;

drop policy if exists "friendships: read own" on public.friendships;
create policy "friendships: read own" on public.friendships
  for select to authenticated
  using ((select auth.uid()) in (from_user, to_user));

drop policy if exists "friendships: send request" on public.friendships;
create policy "friendships: send request" on public.friendships
  for insert to authenticated
  with check (from_user = (select auth.uid()) and status = 'pending');

-- ---------------------------------------------------------------------------
-- Counts of active, visible riders per station (no names).
-- ---------------------------------------------------------------------------
create or replace function public.station_counts()
returns table (station smallint, riders integer)
language sql
stable
security definer
set search_path = ''
as $$
  select c.station, count(*)::integer
  from public.checkins c
  join public.profiles p on p.id = c.user_id
  where c.expires_at > now()
    and not p.banned
    and (not p.ride_quietly or p.id = auth.uid())
  group by c.station;
$$;

revoke all on function public.station_counts() from public, anon;
grant execute on function public.station_counts() to authenticated;

-- ---------------------------------------------------------------------------
-- Riders at MY station. Empty unless I'm checked in there right now.
-- Excludes me, banned riders and riders in Ride quietly mode.
-- M7 adds: exclude riders I blocked or who blocked me.
-- ---------------------------------------------------------------------------
create or replace function public.riders_at_my_station()
returns table (
  id uuid,
  name text,
  avatar_seed integer,
  avatar jsonb,
  friend_status text
)
language sql
stable
security definer
set search_path = ''
as $$
  with mine as (
    select c.station
    from public.checkins c
    where c.user_id = auth.uid() and c.expires_at > now()
  )
  select
    p.id,
    p.name,
    p.avatar_seed,
    p.avatar,
    coalesce(
      (select case
                when f.status = 'accepted' then 'friends'
                when f.from_user = auth.uid() then 'requested'
                else 'incoming'
              end
       from public.friendships f
       where least(f.from_user, f.to_user) = least(p.id, auth.uid())
         and greatest(f.from_user, f.to_user) = greatest(p.id, auth.uid())),
      'none'
    )
  from public.checkins c
  join mine on mine.station = c.station
  join public.profiles p on p.id = c.user_id
  where c.expires_at > now()
    and p.id <> auth.uid()
    and not p.banned
    and not p.ride_quietly
  order by c.expires_at desc
  limit 100;
$$;

revoke all on function public.riders_at_my_station() from public, anon;
grant execute on function public.riders_at_my_station() to authenticated;
